# magisk-swapspace
This module allows for creating a persistent swap space on android 

## Why?
This can be used as a last resort on extremely low-RAM devices to help reduce 
aggressive app killing, or as a fallback on devices with sufficient RAM (on devices without implemented writeback)

It is generally not recommended to use this solely without zRAM, or to give the 
swapfile a higher priority than zRAM, as doing so will extremely reduce the lifespan 
of your device's flash chip ⚠️

## Installation:
- [Download the module archive here](https://github.com/chkndrp/magisk-swapspace/releases/latest/download/magisk-swapspace.zip). There is also a [mirror at SourceForge](https://sourceforge.net/projects/magisk-swapspace)
- Flash it with your superuser manager

[![GitHub Releases](https://img.shields.io/github/downloads/chkndrp/magisk-swapspace/total?style=flat&logo=github&labelColor=black&color=black)](https://github.com/chkndrp/magisk-swapspace/releases) [![SourceForge Downloads](https://img.shields.io/sourceforge/dt/magisk-swapspace?style=flat&logo=sourceforge&labelColor=black&color=black)](https://sourceforge.net/projects/magisk-swapspace/files)

## Action usage:
This module can be controlled and monitored using the 'Action' button
in your superuser manager.

The controls are simple:
  - Volume `UP` (+) button to select next element
  - Volume `DOWN` (-) button to confirm

## Terminal usage:
```
magisk-swapspace <version> by chkndrp
usage: magiskswap <COMMAND> <VALUE> [OPTIONAL]

create <size: GB> [priority] [preserve]
  - Creates swapfile and swaps-on
    (?) [preserve] option enables the previously disabled swapfile

remove [preserve]
  - Permanently swaps-off and deletes swapfile
    (?) [preserve] option only disables it

status [swapon] [swapoff]
  - Prints swapfile size and status

swappiness <0-200> [show] [reset]
  - Controls how agressively Linux swaps anonymous memory

() These commands are presistent across reboots ()
```

## How do I build this from source?
The build requires Linux x86-64, Python 3.10+, `make`, and the [Android NDK](https://developer.android.com/ndk/downloads) (preferably `r30`).

This is because this project contains native code that's required for 
optimal swapfile performance on F2FS (`F2FS_IOC_SET_PIN_FILE` and disabling compression,
which shell commands just cannot do).

```shell
ANDROID_NDK_HOME=/path/to/android-ndk python3 build.py --api 24
```
```shell
# make: Entering directory '/home/user/module/build/helper'
# ... (imagine 'make' output here)
# make: Leaving directory '/home/user/module/build/helper'
# 
# Created /home/user/module/build/magisk-swapspace-x.x.x.zip
# Created /home/user/module/build/magisk-swapspace.zip (for permalink purposes)
```

You can also fork this project and just run the workflow to build

## Requirements
- Magisk 28.O+ 
- KernelSU v1.0.2+ or other equivalent
- Android 7.0+
