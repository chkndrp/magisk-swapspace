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

export SWAPPROP="/data/adb/magisk-swapspace.prop"
export SWAPFILE="/data/adb/magisk-swapspace.swapfile"

export SWAPPINESS_SYSCTL_ENTRY="vm.swappiness"

# Just print a message 
msg(){
    printf '%s\n' "- magisk-swapspace: $1"
}

# Print a messsage and exit
abort() {
    msg "$1"
    exit 1
}

# Get current module version from module.prop
get_module_version() {
    sed -n 's/^version=//p' "$MODPATH/module.prop"
}

# Get current swapfile size
get_swapfile_size() {
    du -sh "$SWAPFILE" | awk '{ print $1 }'
}

# Get current kernel swappiness
get_swappiness() {
    sysctl -n "$SWAPPINESS_SYSCTL_ENTRY"
}

# Get available space in gigabytes
get_available_space_gb() {
    DATA_SPACE="$(df -Pk /data)" || return 1

    printf '%s\n' "$DATA_SPACE" | awk '
        NR == 2 && NF >= 4 && $(NF-2) ~ /^[0-9]+$/ {
            print int($(NF-2) / 1048576)
            found = 1
        }
        END { 
            if (!found) exit 1 
        }
    '
}

# Modify module properties
modifyProp(){
    NAME="$1"
    VARPROP="$2"
    FILE="$SWAPPROP"
    NEW_LINE="$NAME=$VARPROP"

    if [ "$NAME" ] && [ ! "$NAME" = "=" ]; 
        then
            touch "$FILE" 2>/dev/null 
            sed -i "/^${NAME}=/d" "$FILE" 2>/dev/null
            printf '%s\n' "$NEW_LINE" >> "$FILE" 2>/dev/null
    fi
}

# Delete module properties
deleteProp(){
    NAME="$1"
    FILE="$SWAPPROP"

    if [ "$NAME" ] && [ ! "$NAME" = "=" ]; 
        then
            sed -i "/^${NAME}=/d" "$FILE" 2>/dev/null
    fi
}

# Read module properties
readProp() {
    NAME="$1"
    FILE="$SWAPPROP"
    REGEX="s/^$NAME=//p"

    cat "$FILE" 2>/dev/null | sed -n "$REGEX" | head -n 1
}

# Set kernel tune - it's as simple as that
setKernelTune() {
    KEY="$1"
    VALUE="$2"

    sysctl -w -q "$KEY=$VALUE"
}
