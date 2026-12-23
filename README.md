# magisk-swapspace

This module allows for creating a persistent swap space on android 

## Installation:
* [Download the module archive here](https://github.com/chkndrp/magisk-swapspace/releases/latest/download/magiskswapspace.zip)
* Flash it in magisk app, or using command line

## Action usage:
This module can be controlled and monitored using the 'Action' button
in your SuperUser manager.

The controls are simple:
  - Volume UP (+) button to select next element
  - Volume DOWN (-) button to confirm

## Terminal usage:
```
magisk-swapspace by chkndrp ⓒ GPL-2.0-only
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

## ⚠️ Warning ⚠️
- Using on-disk `swap` on flash chips is **not recomended** and could result in highly reduced lifespan.

## Requirements
- Magisk 28.O+ 
- KernelSU v1.0.2+ or other equivalent
