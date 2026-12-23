# magisk-swapspace
This module allows for creating a persistent swap space on android 

## Why?
This can be used as a last resort on extremely low-RAM devices to help reduce 
aggressive app killing, or as a fallback on devices with sufficient RAM.

It is generally not recommended to use this solely without zRAM, or to give the 
swapfile a higher priority than zRAM, as doing so will extremely reduce the lifespan 
of your device's flash chip ⚠️

## Installation:
- [Download the module archive here](https://github.com/chkndrp/magisk-swapspace/releases/latest/download/magiskswapspace.zip)
- Flash it in Magisk app, or use command line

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

## How do i build this from source?
Just run the build script at the root of the repo. The minimum requirement for this is `~python3.10`:

```shell
python build.py
```
```shell
# Created /home/user/module/build/magisk-swapspace-x.x.x.zip
# Created /home/user/module/build/magisk-swapspace.zip (for permalink purposes)
```

## Requirements
- Magisk 28.O+ 
- KernelSU v1.0.2+ or other equivalent
