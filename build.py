#!/usr/bin/env python3

"""Build script for the module/ directory"""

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

import argparse
import os
import platform
import re
import shutil
import subprocess
import tempfile
import zipfile

from pathlib import Path

ROOT = Path(__file__).resolve().parent
MODULE_DIR = ROOT / "module"
HELPER_DIR = ROOT / "helper"
PACKAGE_FILES = ("LICENSE", "README.md", "CHANGELOG.md", "update.json")

MODULE_ID_PATTERN = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]*\Z")
VERSION_PATTERN = re.compile(r"v?[0-9]+(?:\.[0-9]+)*\Z")

def read_module_metadata() -> tuple[str, str]:
    """Reads and validates the module ID & version from module.prop."""

    module_prop = MODULE_DIR / "module.prop"
    if not module_prop.is_file():
        raise FileNotFoundError(f"Missing {module_prop}")

    properties: dict[str, list[str]] = {"id": [], "version": []}
    for line in module_prop.read_text(encoding="utf-8").splitlines():
        key, separator, value = line.partition("=")
        key = key.strip()

        if separator and key in properties:
            properties[key].append(value.strip())

    module_ids = properties["id"]
    if len(module_ids) != 1 or not MODULE_ID_PATTERN.fullmatch(module_ids[0]):
        raise ValueError(f"Invalid or missing ID in {module_prop}")

    versions = properties["version"]
    if len(versions) != 1 or not VERSION_PATTERN.fullmatch(versions[0]):
        raise ValueError(f"Invalid or missing version in {module_prop}")

    return module_ids[0], versions[0]


def ndk_bin_directory(ndk: Path) -> Path | None:
    """Returns the Linux NDK toolchain bin directory, if present."""

    bin_dir = ndk / "toolchains" / "llvm" / "prebuilt" / "linux-x86_64" / "bin"
    if (bin_dir / "clang").is_file():
        return bin_dir
    return None


def find_ndk(requested_ndk: str | None) -> Path:
    """Finds the explicitly configured Android NDK."""

    if platform.system() != "Linux":
        raise RuntimeError("Building the module requires Linux")

    ndk_path = (
        requested_ndk or os.environ.get("ANDROID_NDK_HOME")
        or os.environ.get("ANDROID_NDK_ROOT")
    )
    if not ndk_path:
        raise ValueError("Set ANDROID_NDK_HOME or pass --ndk /path/to/android-ndk")

    ndk = Path(ndk_path).expanduser().resolve()
    if not ndk_bin_directory(ndk):
        raise FileNotFoundError(f"Android NDK compiler not found under {ndk}")

    return ndk


def build_helpers(ndk: Path, destination: Path, api: int | None = None) -> None:
    """Builds native helpers into the package staging directory."""

    command = [
        "make",
        "-C", str(HELPER_DIR),
        f"NDK_ROOT={ndk}",
        f"OUT_DIR={destination}"
    ]

    if api is not None:
        command.append(f"ANDROID_API={api}")

    subprocess.run(command, check=True)


def main() -> None:
    """Builds a zip archive of the module directory."""

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "-n", "--ndk",
        help="Android NDK root. If not set, ANDROID_NDK_HOME env variable is required",
    )
    parser.add_argument(
        "-a", "--api",
        type=int,
        default=os.environ.get("ANDROID_API"),
        help="Android target API level. If not set, ANDROID_API env variable is required",
    )
    arguments = parser.parse_args()

    if arguments.api is None:
        parser.error("set --api or ANDROID_API environment variable")
    if arguments.api <= 0:
        parser.error("--api must be a positive integer")

    module_id, version = read_module_metadata()
    ndk = find_ndk(arguments.ndk)

    required_files = [ROOT / name for name in PACKAGE_FILES]
    missing_files = [path for path in required_files if not path.is_file()]

    if missing_files:
        missing = ", ".join(str(path) for path in missing_files)
        raise FileNotFoundError(f"Missing package file(s): {missing}")

    build_dir = ROOT / "build"
    build_dir.mkdir(exist_ok=True)

    archive_path = build_dir / f"{module_id}-{version}.zip"
    permalink_path = build_dir / f"{module_id}.zip"

    with tempfile.TemporaryDirectory(prefix=f"{module_id}-") as temp:
        temp_dir = Path(temp)

        for item in MODULE_DIR.iterdir():
            destination = temp_dir / item.name

            if item.is_dir():
                shutil.copytree(item, destination)
            else:
                shutil.copy2(item, destination)

        for source in required_files:
            shutil.copy2(source, temp_dir / source.name)

        build_helpers(ndk, temp_dir / "helper", arguments.api)

        with zipfile.ZipFile(archive_path,
            mode="w",
            compression=zipfile.ZIP_DEFLATED,
            compresslevel=9,
        ) as archive:
            for path in sorted(temp_dir.rglob("*")):
                if path.is_file():
                    archive.write(path, path.relative_to(temp_dir).as_posix())
                elif not any(path.iterdir()):
                    archive.write(path, path.relative_to(temp_dir).as_posix() + "/")

    shutil.copy2(archive_path, permalink_path)

    print()
    print(f"Created {archive_path}")
    print(f"Created {permalink_path} (for permalink purposes)")


if __name__ == "__main__":
    main()
