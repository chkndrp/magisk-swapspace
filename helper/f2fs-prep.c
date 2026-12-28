/*
 *  This module allows for creating a persistent swap space on android 
 *  Copyright (C) 2027 chkndrp
 *
 *  This program is free software; you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License version 2 as
 *  published by the Free Software Foundation.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License along
 *  with this program; if not, see <https://www.gnu.org/licenses/>.
*/

#define _GNU_SOURCE
#define _FILE_OFFSET_BITS 64

#include <errno.h>
#include <fcntl.h>
#include <linux/f2fs.h>
#include <linux/fs.h>
#include <linux/magic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <sys/vfs.h>
#include <unistd.h>

/* Exit status 1 is reserved for failures before the helper starts. */
enum {
	PREP_OK = 0,
	PREP_ERROR = 2,
	PREP_UNSUPPORTED = 3,
};

static int report_error(const char *operation, const char *path)
{
	int saved_errno = errno;

	fprintf(stderr, "f2fs-prep: %s failed for %s: %s!\n",
		operation, path, strerror(saved_errno));

	return PREP_ERROR;
}

static int report_operation_error(const char *operation, const char *path)
{
	int saved_errno = errno;

	report_error(operation, path);

	if (saved_errno == ENOTTY || saved_errno == EOPNOTSUPP || saved_errno == ENOSYS)
		return PREP_UNSUPPORTED;

	return PREP_ERROR;
}

static int prepare_file(const char *path, uint64_t size_bytes)
{
	struct statfs filesystem;
	struct stat file;

	uint32_t flags;
	uint32_t pin = 1;

	int fd = open(path, O_RDWR | O_CLOEXEC | O_NOFOLLOW);
	int result;

	if (fd == -1)
		return report_error("open", path);

	if (fstat(fd, &file) == -1) {
		result = report_error("fstat", path);
		goto out;
	}

	if (size_bytes && file.st_size != 0) {
		fprintf(stderr, "f2fs-prep: %s is not empty!\n", path);
		result = PREP_ERROR;
		goto out;
	}

	if (fstatfs(fd, &filesystem) == -1) {
		result = report_error("fstatfs", path);
		goto out;
	}

	if ((unsigned long)filesystem.f_type != F2FS_SUPER_MAGIC) {
		result = PREP_OK;
		goto out;
	}

	if (ioctl(fd, FS_IOC_GETFLAGS, &flags) == -1) {
		result = report_operation_error("FS_IOC_GETFLAGS", path);
		goto out;
	}

	if (flags & FS_COMPR_FL) {
		flags &= (uint32_t)~FS_COMPR_FL;
		if (ioctl(fd, FS_IOC_SETFLAGS, &flags) == -1) {
			result = report_operation_error("disabling F2FS compression", path);
			goto out;
		}
	}

	if (ioctl(fd, F2FS_IOC_SET_PIN_FILE, &pin) == -1) {
		result = report_operation_error("F2FS_IOC_SET_PIN_FILE", path);
		goto out;
	}

	if (size_bytes && fallocate64(fd, 0, 0, (off64_t)size_bytes) == -1) {
		result = report_operation_error("fallocate", path);
		if (result == PREP_UNSUPPORTED) {
			pin = 0;
			if (ioctl(fd, F2FS_IOC_SET_PIN_FILE, &pin) == -1)
				result = report_error("unpinning after failed fallocate!", path);
		}
		goto out;
	}

	result = PREP_OK;
out:
	close(fd);
	return result;
}

int main(int argc, char **argv)
{
	uint64_t size_bytes = 0;

	if (argc != 2 && argc != 3) {
		fprintf(stderr, "usage: %s FILE [SIZE_KB]\n", argv[0]);
		return 2;
	}

	if (argc == 3) {
		char *end;
		unsigned long long size_kb;

		errno = 0;

		size_kb = strtoull(argv[2], &end, 10);
		if (argv[2][0] < '0' || argv[2][0] > '9' || *end != '\0' ||
		    errno == ERANGE || size_kb == 0 || size_kb > INT64_MAX / 1024) {
				fprintf(stderr, "f2fs-prep: invalid size in KiB: %s!\n", argv[2]);
				return 2;
		}

		size_bytes = size_kb * 1024;
	}

	return prepare_file(argv[1], size_bytes);
}
