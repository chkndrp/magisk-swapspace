#  This module allows for creating a persistent swap space on android 
#  Copyright (C) 2027 chkndrp
#
#  This program is free software; you can redistribute it and/or modify
#  it under the terms of the GNU General Public License version 2 as
#  published by the Free Software Foundation.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License along
#  with this program; if not, see <https://www.gnu.org/licenses/>.

NDK_ROOT ?= $(if $(ANDROID_NDK_HOME),$(ANDROID_NDK_HOME),$(ANDROID_NDK_ROOT))
OUT_DIR ?= ../build/helper
TOOLCHAIN := $(NDK_ROOT)/toolchains/llvm/prebuilt/linux-x86_64/bin

CFLAGS := -std=c11 -O2 -Wall -Wextra -Werror \
    -ffunction-sections -fdata-sections -fPIE \
    -fstack-protector-strong \
    -Wformat=2 -Werror=format-security \
    -D_FORTIFY_SOURCE=2

LDFLAGS := -pie \
    -Wl,--gc-sections \
    -Wl,-z,relro,-z,now \
    -Wl,-z,noexecstack \
    -Wl,--no-undefined

.PHONY: all arm64 arm x86_64 x86
all: arm64 arm x86_64 x86

arm64: TARGET := aarch64-linux-android
arm: TARGET := armv7a-linux-androideabi
x86_64: TARGET := x86_64-linux-android
x86: TARGET := i686-linux-android

arm64 arm x86_64 x86:
	@test -n "$(ANDROID_API)" || { \
		echo "Set ANDROID_API to an Android target API level" >&2; \
		exit 1; \
	}

	@test -n "$(NDK_ROOT)" || { \
		echo "Set ANDROID_NDK_HOME, ANDROID_NDK_ROOT, or NDK_ROOT" >&2; \
		exit 1; \
	}

	@mkdir -p "$(OUT_DIR)"
	
	"$(TOOLCHAIN)/clang" \
	--target="$(TARGET)$(ANDROID_API)" $(CFLAGS) $(LDFLAGS) \
	-o "$(OUT_DIR)/f2fs-prep-$@" f2fs-prep.c
	
	chmod 755 "$(OUT_DIR)/f2fs-prep-$@"
