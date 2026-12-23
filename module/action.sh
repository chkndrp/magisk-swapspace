#!/system/bin/sh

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

# Import common functions from file
# shellcheck disable=SC1091
. "$MODPATH/common.sh"

MODULE_VERSION="$(sed -n 's/^version=//p' "$MODPATH/module.prop")" 
if [ -z "$MODULE_VERSION" ]; 
    then abort "module version is missing"
fi

MAGISKSWAP="$MODPATH/system/bin/magiskswap"
if [ ! -f "$MAGISKSWAP" ]; 
    then abort "'magiskswap' script not found at $MAGISKSWAP"
fi

GETEVENT="$(command -v getevent 2>/dev/null)" 
if [ -z "$GETEVENT" ];
    then abort "getevent command not found, navigation won't work"
fi


# Doesn't actually clear the screen, it just moves the cursor (crazy)
clear_screen() {
    printf '\033[H\033[J\n'
}

read_key() {
    while true;
        do
            EVENT="$("$GETEVENT" -lqc 1)" || abort "failed to read input events"

            case "$EVENT" in
                *KEY_VOLUMEUP*DOWN*) 
                    KEY="UP"
                    return 0 
                ;;
                *KEY_VOLUMEDOWN*DOWN*)
                    KEY="DOWN"
                    return 0 
                ;;
            esac

    done
}

pause_for_key() {
    printf '\nPress [Vol+] or [Vol-] to continue...\n'
    read_key
}

select_menu() {
    MENU_TITLE="$1"
    MENU_SUB="$2"

    shift 2
    MENU_IDX=1

    while true
        do
            clear_screen

            if [ "${MENU_SHOW_SWAPS:-false}" = "true" ]; 
                then print_swaps_report
            fi

            printf '\n========================================\n %s\n' "$MENU_TITLE"
            if [ -n "$MENU_SUB" ]
                then printf ' %s\n' "$MENU_SUB"
            fi
            printf '========================================\n'

            I=1
            for ITEM in "$@" 
                do
                    if [ "$I" -eq "$MENU_IDX" ]; 
                        then printf '  > [%d] %s\n' "$I" "$ITEM"
                        else printf '    [%d] %s\n' "$I" "$ITEM"
                    fi
                    I=$((I + 1))
            done

            printf '%s\n' '----------------------------------------'
            printf ' [Vol+] Next   [Vol-] Select\n'
            read_key

            case "$KEY" in
                UP)
                    MENU_IDX=$((MENU_IDX + 1))
                    if [ "$MENU_IDX" -gt $# ]
                        then MENU_IDX=1
                    fi
                ;;
                DOWN)
                    MENU_CHOICE="$MENU_IDX"

                    clear_screen
                    return 0
                ;;
            esac
    done
}

confirm() {
    select_menu "$1" "$2" "${3:-Confirm}" "Cancel"
    [ "$MENU_CHOICE" -eq 1 ]
}

pick_step_number() {
    PICK_LABEL="$1"
    PICK_VAL="$2"
    PICK_MIN="$3"
    PICK_MAX="$4"
    PICK_STEP="$5"
    PICK_UNIT="$6"
    PICK_ACTION=1

    if [ "$PICK_VAL" -lt "$PICK_MIN" ] 
        then PICK_VAL="$PICK_MIN"
    fi

    if [ "$PICK_VAL" -gt "$PICK_MAX" ]
        then PICK_VAL="$PICK_MAX"
    fi

    while true
        do
            clear_screen
            printf '\n----------------------------------------\n'
            printf ' %s\n' "$PICK_LABEL"
            printf ' Value: %d %s\n' "$PICK_VAL" "$PICK_UNIT"
            printf '%s\n' '----------------------------------------'
            I=1

            for PICK_TEXT in "Increase by $PICK_STEP" \
            "Decrease by $PICK_STEP" \
            "Confirm" \
            "Cancel / Back"; 
                do
                    if [ "$PICK_ACTION" -eq "$I" ]; 
                        then printf '  > [%d] %s\n' "$I" "$PICK_TEXT"
                        else printf '    [%d] %s\n' "$I" "$PICK_TEXT"
                    fi

                    I=$((I + 1))
            done

            printf '%s\n' '----------------------------------------'
            printf ' [Vol+] Next   [Vol-] Select\n'
            read_key

            case "$KEY" in
                UP)
                    PICK_ACTION=$((PICK_ACTION + 1))
                    if [ "$PICK_ACTION" -gt 4 ]
                        then PICK_ACTION=1
                    fi
                ;;
                DOWN)
                    case "$PICK_ACTION" in
                        1) 
                            PICK_VAL=$((PICK_VAL + PICK_STEP)); 
                            if [ ! "$PICK_VAL" -le "$PICK_MAX" ] 
                                then PICK_VAL="$PICK_MAX" 
                            fi
                        ;;
                        2) 
                            PICK_VAL=$((PICK_VAL - PICK_STEP));
                            if [ ! "$PICK_VAL" -ge "$PICK_MIN" ]
                                then PICK_VAL="$PICK_MIN" 
                            fi
                        ;;
                        3) 
                            PICKED_VAL="$PICK_VAL"
                            clear_screen
                            return 0 
                        ;;
                        4) 
                            clear_screen
                            return 1
                        ;;
                    esac
                    ;;
            esac
    done
}

run_and_pause() {
    printf '\n'
    sh "$MAGISKSWAP" "$@"
    pause_for_key
}

is_swap_mounted() {
    if [ -r /proc/swaps ]
        then grep -Fq "$SWAPFILE" /proc/swaps 2>/dev/null
    fi
}

get_cur_swappiness() {
    CUR_SW="$(get_swappiness 2>/dev/null)"
    if [ -n "$CUR_SW" ]
        then 
            if ! printf '%s' "$CUR_SW"
                then printf 'unknown'
            fi
    fi
}

get_summary_line() {
    EN_PROP="$(readProp ENABLE-SWAP)"
    SW_SIZE=""

    if [ -f "$SWAPFILE" ]
        then SW_SIZE="$(get_swapfile_size 2>/dev/null)"
    fi

    if [ "$EN_PROP" = "true" ]; 
        then is_swap_mounted && \
            SWAP_STATE="Active (${SW_SIZE:-?})" || \
            SWAP_STATE="Enabled/Off (${SW_SIZE:-?})"
    elif [ -f "$SWAPFILE" ]; 
        then SWAP_STATE="Preserved (${SW_SIZE:-?})"
        else SWAP_STATE="Disabled"
    fi

    printf 'Swap: %s | Swappiness: %s' "$SWAP_STATE" "$(get_cur_swappiness)"
}

print_swap_entries() {
    if [ ! -r "$1" ]; 
        then
            msg "cannot read $1"
            return 1
    fi

    awk '
        function size(kib) {
            if (kib >= 1073741824) return sprintf("%.2f TiB", kib / 1073741824)
            if (kib >= 1048576) return sprintf("%.2f GiB", kib / 1048576)
            if (kib >= 1024) return sprintf("%.2f MiB", kib / 1024)
            return sprintf("%.0f KiB", kib)
        }

        NR > 1 {
            count++
            printf " [%d] %s\n     Type: %s | Priority: %s\n", count, $1, $2, $5
            if ($3 > 0) printf "     Used: %s / %s (%.1f%%)\n", size($4), size($3), 100 * $4 / $3
            else printf "     Used: %s / %s\n", size($4), size($3)
        }

        END { 
            if (NR && !count) print " No active swap devices." 
        }
    ' "$1" || {
        msg "failed to read swap entries from $1"
        return 1
    }
}

print_swaps_report() {
    SWAPFILE_INFO="not created"
    if [ -f "$SWAPFILE" ]; 
        then
            SW_SIZE="$(get_swapfile_size 2>/dev/null)"
            is_swap_mounted && \
                SWAPFILE_INFO="$SWAPFILE (${SW_SIZE:-?}, mounted)" || \
                SWAPFILE_INFO="$SWAPFILE (${SW_SIZE:-?}, not mounted)"
    fi

    printf '\n========================================\n %s \n========================================\n'\
        'Swapspace Status & /proc/swaps'

    for PROP in ENABLE-SWAP SWAP-PRIORITY; 
        do
            VAL="$(readProp "$PROP")"
            printf ' %-16s : %s\n' "$PROP" "${VAL:-unset}"
    done

    printf ' %-16s : %s\n' "SWAPFILE" "$SWAPFILE_INFO"

    for PROP in SWAPPINESS BACKUP-SWAP; 
        do
            VAL="$(readProp "$PROP")"
            if [ "$PROP" = "SWAPPINESS" ]; 
                then printf ' %-16s : %s (system: %s)\n' "$PROP" "${VAL:-unset}" "$(get_cur_swappiness)"
                else printf ' %-16s : %s\n' "$PROP" "${VAL:-unset}"
            fi
    done

    printf '\n'
    print_swap_entries /proc/swaps
}

menu_status() {
    while true; 
        do
            MENU_SHOW_SWAPS=true

            select_menu "Navigation" "" \
                "Refresh /proc/swaps" \
                "Temporarily swap-on" \
                "Temporarily swap-off" \
                "Back"

            MENU_SHOW_SWAPS=false

            case "$MENU_CHOICE" in
                1) continue ;;
                2) run_and_pause status swapon ;;
                3) run_and_pause status swapoff ;;
                4) return 0 ;;
            esac
    done
}

pick_priority() {
    CHOSEN_PRIO=""

    select_menu "Select Swap Priority" "Higher priority = Preferred by kernel" \
        "Default (no priority flag)" \
        "Low (0)" \
        "Normal (10)" \
        "High (100)" \
        "Very High (1000)" \
        "Custom (0-32767)" \
        "Cancel"

    case "$MENU_CHOICE" in
        1) CHOSEN_PRIO="" ;;
        2|3|4|5) 
            set -- 0 10 100 1000
            shift $((MENU_CHOICE - 2))
            CHOSEN_PRIO="$1"
        ;;
        6)
            if ! pick_step_number "Custom Priority (hundreds)" 0 0 32767 100 ""
                then return 1
            fi
            if ! pick_step_number "Custom Priority (tens)" "$PICKED_VAL" 0 32767 10 ""
                then return 1
            fi
            if ! pick_step_number "Custom Priority (ones)" "$PICKED_VAL" 0 32767 1 "" 
                then return 1
            fi

            CHOSEN_PRIO="$PICKED_VAL"
        ;;
        7) return 1 ;;
    esac
}

menu_create() {
    CREATE_MODE="new"

    if [ -f "$SWAPFILE" ] && [ "$(readProp ENABLE-SWAP)" != "true" ]; 
        then
            SW_SIZE="$(get_swapfile_size 2>/dev/null)"

            select_menu "Existing swapfile found" "Swapfile size: ${SW_SIZE:-?}" \
                "Enable existing swapfile" \
                "Create new swapfile (overwrite)" \
                "Back"

            case "$MENU_CHOICE" in
                1) CREATE_MODE="preserve" ;;
                2) CREATE_MODE="new" ;;
                3) return 0 ;;
            esac
    fi

    if [ "$CREATE_MODE" = "preserve" ]; 
        then
            if ! pick_priority
                then return 0
            fi

            if ! confirm "Confirm enabling swapfile" "Enable swapfile (priority: ${CHOSEN_PRIO:-default})" "Confirm"
                then return 0
            fi

            CREATE_ARG="preserve"
        else
            if ! AVAIL_GB="$(get_available_space_gb)"; 
                then
                    msg "cannot determine available space on /data"
                    pause_for_key
                    return 0
            fi

            if [ "$AVAIL_GB" -lt 1 ];
                then
                    printf '\n'
                    msg "insufficient space ($AVAIL_GB GB available on /data)"

                    pause_for_key
                    return 0
            fi

            MAX_GB="$AVAIL_GB"
            if [ "$MAX_GB" -gt 1024 ]
                then MAX_GB=1024
            fi

            START_GB=2
            if [ "$MAX_GB" -lt 2 ]
                then START_GB=1
            fi

            if ! pick_step_number "Swapfile Size (${AVAIL_GB} GB free on /data)" "$START_GB" 1 "$MAX_GB" 1 "GB"
                then return 0
            fi

            CREATE_ARG="$PICKED_VAL"

            if ! pick_priority
                then return 0
            fi

            WARN_SUB="Create ${CREATE_ARG} GB swapfile (priority: ${CHOSEN_PRIO:-default})"
            if [ -f "$SWAPFILE" ]
                then WARN_SUB="${WARN_SUB} [replaces existing]"
            fi

            confirm "Confirm Create Swapspace" "$WARN_SUB" "Confirm & create" || return 0
    fi

    printf '\n'
    if [ "$CREATE_MODE" = "new" ]
        then msg "creating swapspace, please wait..."
    fi

    sh "$MAGISKSWAP" create "$CREATE_ARG" ${CHOSEN_PRIO:+"$CHOSEN_PRIO"} && { 
        printf '\n'
        print_swap_entries /proc/swaps; 
    }
    pause_for_key
}

menu_remove() {
    if [ ! -f "$SWAPFILE" ] && [ "$(readProp ENABLE-SWAP)" != "true" ]
        then
            printf '\n'
            msg "no swapfile configuration found, create swapfile first!"

            pause_for_key
            return 0
    fi

    select_menu "Delete or disable swapfile" "$(get_summary_line)" \
        "Disable swapfile" \
        "Delete swapfile" \
        "Back"

    case "$MENU_CHOICE" in
        1)
            if ! confirm "Confirm disabling swapfile" "Swapfile will be disabled and kept on disk" "Confirm" 
                then return 0
            fi
            run_and_pause remove preserve
            ;;
        2)
            if ! confirm "Confirm deleting swapfile" "Swapfile ($SWAPFILE) will be deleted" "Confirm"
                then return 0
            fi
            run_and_pause remove
            ;;
        3) return 0 ;;
    esac
}

apply_swappiness() {
    if [ "$1" -eq 0 ]; 
        then 
            if ! confirm "Confirm disabling swappiness" \
            "WARNING: Background apps may get killed instantly" \
            "Confirm (not recommended)" 
                then return 0
            fi
        fi
    run_and_pause swappiness "$1"
}

menu_swappiness() {
    while true
        do
            SW_SAVED="$(readProp SWAPPINESS)"
            SW_BAK="$(readProp BACKUP-SWAP)"

            select_menu "Manage Persistent Swappiness" \
            "Live: $(get_cur_swappiness) | Saved: ${SW_SAVED:-unset} | Backup: ${SW_BAK:-unset}" \
                "Presets (60 / 100 / 150 / 200)" \
                "Custom value (0-200)" \
                "Reset to original value" \
                "Show swappiness details" \
                "Back"

            case "$MENU_CHOICE" in
                1)
                    select_menu "Swappiness Presets" "Current vm.swappiness: $(get_cur_swappiness)" \
                        "60 (Balanced / default)" \
                        "100 (Equal RAM & swap)" \
                        "150 (Aggressive swap)" \
                        "200 (Maximum swap)" \
                        "Back"

                    set -- 60 100 150 200
                    if [ "$MENU_CHOICE" -le $# ];
                        then
                            shift $((MENU_CHOICE - 1))
                            apply_swappiness "$1"
                        else continue
                    fi
                ;;
                2)
                    START_SW="$(get_swappiness 2>/dev/null)"
                    case "$START_SW" in
                        ''|*[!0-9]*) START_SW=60 ;;
                        *) START_SW=$((START_SW / 10 * 10)) ;;
                    esac

                    if ! pick_step_number "Custom Swappiness (tens)" "$START_SW" 0 200 10 "" ; 
                        then continue
                    fi

                    apply_swappiness "$PICKED_VAL"
                ;;
                3) run_and_pause swappiness reset ;;
                4) run_and_pause swappiness show ;;
                5) return 0 ;;
            esac
    done
}

while true
    do
        select_menu "magisk-swapspace action $MODULE_VERSION" "$(get_summary_line)" \
            "Check module and swap status" \
            "Create or enable swapspace" \
            "Remove or disable swapspace" \
            "Manage swappiness" \
            "Exit"

        case "$MENU_CHOICE" in
            1) menu_status ;;
            2) menu_create ;;
            3) menu_remove ;;
            4) menu_swappiness ;;
            5) 
                printf '\n'
                msg "exiting action"
                exit 0 
            ;;
        esac
done
