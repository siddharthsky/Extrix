cat << 'EOF' > /tmp/custom_led_configuration.sh
#!/bin/sh
# ==============================================================================
# Custom LED Configuration for OpenWrt (Jio AirFiber AX6000 / JIDU6J11 / 6111 / 6401)
# Author: AlphaBeastInd (https://github.com/AlphaBeastInd/JIDU_LED_CONTROL)
# License: GNU GPL v3.0
# Credits & Inspiration:
#   - u/dapotatopapi (https://www.reddit.com/user/dapotatopapi/)
#   - RandomDelta6 (https://github.com/RandomDelta6/Jio-Router-LED-Configuration)
# ==============================================================================
set -e

SIG_ID="alphabeastind_custom_led_v4"
SELF_PATH="$0"

print_banner() {
    echo "================================================================"
    echo "  Custom LED Configuration for OpenWrt  |  by AlphaBeastInd"
    echo "  Repo: https://github.com/AlphaBeastInd/JIDU_LED_CONTROL"
    echo "  Credits: u/dapotatopapi & RandomDelta6"
    echo "================================================================"
}

is_installed() {
    [ -f /usr/bin/custom_led_configuration.sh ] || \
    [ -f /usr/sbin/custom-led-configuration ] || \
    [ -f /etc/init.d/custom-led-configuration ] || \
    [ -f /etc/config/custom_led_configuration ] || \
    [ -f /etc/hotplug.d/dhcp/90-custom-led-connect ] || \
    [ -f /www/luci-static/resources/view/system/custom_led_configuration.js ] || \
    [ -f /usr/share/luci/menu.d/luci-app-custom-led-configuration.json ] || \
    [ -f /usr/share/rpcd/acl.d/luci-app-custom-led-configuration.json ]
}

restore_stock_leds() {
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        case "${d##*/}" in
            *red*status*|*status*red*|*green*status*|*status*green*|*blue*status*|*status*blue*)
                echo "none" > "$d/trigger" 2>/dev/null || true
                echo "0" > "$d/brightness" 2>/dev/null || true
                ;;
        esac
    done
}

do_uninstall() {
    if ! is_installed; then
        echo "Already uninstalled - Custom LED Configuration is not present on this router."
        exit 0
    fi

    echo "[1/4] Stopping and disabling custom-led-configuration service..."
    if [ -x /etc/init.d/custom-led-configuration ]; then
        /etc/init.d/custom-led-configuration stop 2>/dev/null || true
        /etc/init.d/custom-led-configuration disable 2>/dev/null || true
    fi
    killall -9 custom-led-configuration 2>/dev/null || true

    echo "[2/4] Removing daemon, config, CLI manager, hotplug, and LuCI files..."
    rm -f /usr/sbin/custom-led-configuration \
          /etc/init.d/custom-led-configuration \
          /etc/config/custom_led_configuration \
          /etc/hotplug.d/dhcp/90-custom-led-connect \
          /www/luci-static/resources/view/system/custom_led_configuration.js \
          /usr/share/luci/menu.d/luci-app-custom-led-configuration.json \
          /usr/share/rpcd/acl.d/luci-app-custom-led-configuration.json \
          /tmp/custom_led_ping1 \
          /tmp/custom_led_ping2 \
          /tmp/custom_led_state \
          /tmp/custom_led_state.tmp \
          /tmp/custom_led_dev_conn

    echo "[3/4] Cleaning sysupgrade persistence and rc.local..."
    if [ -f /etc/sysupgrade.conf ]; then
        sed -i '/\/usr\/bin\/custom_led_configuration\.sh/d' /etc/sysupgrade.conf
        sed -i '/\/usr\/sbin\/custom-led-configuration/d' /etc/sysupgrade.conf
        sed -i '/\/etc\/init\.d\/custom-led-configuration/d' /etc/sysupgrade.conf
        sed -i '/\/etc\/config\/custom_led_configuration/d' /etc/sysupgrade.conf
        sed -i '/90-custom-led-connect/d' /etc/sysupgrade.conf
        sed -i '/custom_led_configuration\.js/d' /etc/sysupgrade.conf
        sed -i '/luci-app-custom-led-configuration\.json/d' /etc/sysupgrade.conf
    fi
    if [ -f /etc/rc.local ]; then
        sed -i '/# BEGIN CUSTOM_LED_CONFIGURATION/,/# END CUSTOM_LED_CONFIGURATION/d' /etc/rc.local
    fi

    echo "[4/4] Resetting hardware LEDs and refreshing LuCI..."
    restore_stock_leds
    rm -f /usr/bin/custom_led_configuration.sh
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache
    /etc/init.d/rpcd restart 2>/dev/null || true

    echo "Uninstalled completely! All Custom LED Configuration files have been removed."
}

do_install() {
    echo "[1/6] Stopping any running instance and clearing conflicting stock LED triggers..."
    if [ -x /etc/init.d/custom-led-configuration ]; then
        /etc/init.d/custom-led-configuration stop 2>/dev/null || true
    fi
    killall -9 custom-led-configuration 2>/dev/null || true
    rm -f /tmp/custom_led_state /tmp/custom_led_state.tmp /tmp/custom_led_dev_conn

    while uci -q show system | grep -Eq "\.sysfs='?(red:status|green:status|blue:status)'?"; do
        cfg=$(uci -q show system | grep -E "\.sysfs='?(red:status|green:status|blue:status)'?" | head -n 1 | cut -d. -f2)
        [ -n "$cfg" ] && uci delete "system.$cfg" 2>/dev/null || break
    done
    uci commit system 2>/dev/null || true
    /etc/init.d/led reload 2>/dev/null || true

    echo "[2/6] Configuring /etc/config/custom_led_configuration..."
    if [ ! -f /etc/config/custom_led_configuration ]; then
        cat << 'CFG' > /etc/config/custom_led_configuration
config global 'settings'
    option enabled '1'
    option overheat_override '1'
    option overheat_temp '60'
    option ping_limit '50'
    option ping_en1 '0'
    option ping_target1 '165.21.83.88'
    option ping_en2 '0'
    option ping_target2 '119.73.128.1'
    option signature 'alphabeastind_custom_led_v4'

config state 'overheat'
    option color 'violet'
    option mode 'blink'

config state 'night'
    option color 'off'
    option start_hour '23'
    option end_hour '6'

config state 'unplugged'
    option color 'red'
    option mode 'solid'

config state 'no_internet'
    option color 'red'
    option mode 'blink'

config state 'high_ping'
    option color 'yellow'
    option mode 'blink'

config state 'vpn_online'
    option color 'cyan'
    option mode 'solid'

config state 'lan_online'
    option color 'green'
    option mode 'solid'

config state 'usb_online'
    option color 'blue'
    option mode 'solid'

config state 'adguard'
    option color 'blue'
    option mode 'blink'

config state 'device_connected'
    option color 'cyan'
    option mode 'blink'
CFG
    else
        uci set custom_led_configuration.settings.signature="$SIG_ID"
        if ! uci -q get custom_led_configuration.device_connected >/dev/null; then
            uci set custom_led_configuration.device_connected='state'
            uci set custom_led_configuration.device_connected.color='cyan'
            uci set custom_led_configuration.device_connected.mode='blink'
        fi
        uci commit custom_led_configuration
    fi

    echo "[3/6] Installing low-CPU zero-flash-write daemon /usr/sbin/custom-led-configuration..."
    cat << 'DAEMON' > /usr/sbin/custom-led-configuration
#!/bin/sh
# Custom LED Configuration Daemon (Low-CPU, Zero-Flash-Write 2-Layer Engine)
# Author: AlphaBeastInd (https://github.com/AlphaBeastInd/JIDU_LED_CONTROL)

find_led_dir() {
    col="$1"
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        name="${d##*/}"
        case "$name" in
            *"$col"*status*|*status*"$col"*)
                echo "$d"
                return 0
                ;;
        esac
    done
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        name="${d##*/}"
        case "$name" in
            *wlan*|*phy*|*wifi*) continue ;;
            *"$col"*)
                echo "$d"
                return 0
                ;;
        esac
    done
    echo "/sys/class/leds/${col}:status"
}

RED_DIR=$(find_led_dir red)
GREEN_DIR=$(find_led_dir green)
BLUE_DIR=$(find_led_dir blue)

R_MAX=255
G_MAX=255
B_MAX=255
[ -r "$RED_DIR/max_brightness" ] && read -r R_MAX < "$RED_DIR/max_brightness" 2>/dev/null || true
[ -r "$GREEN_DIR/max_brightness" ] && read -r G_MAX < "$GREEN_DIR/max_brightness" 2>/dev/null || true
[ -r "$BLUE_DIR/max_brightness" ] && read -r B_MAX < "$BLUE_DIR/max_brightness" 2>/dev/null || true

PING1_FILE="/tmp/custom_led_ping1"
PING2_FILE="/tmp/custom_led_ping2"
STATE_FILE="/tmp/custom_led_state"
MAIN_PID="$$"
LAST_HW_COL=""

set_raw_solid() {
    [ -d "$RED_DIR" ] && { echo "none" > "$RED_DIR/trigger" 2>/dev/null; echo "$1" > "$RED_DIR/brightness" 2>/dev/null; }
    [ -d "$GREEN_DIR" ] && { echo "none" > "$GREEN_DIR/trigger" 2>/dev/null; echo "$2" > "$GREEN_DIR/brightness" 2>/dev/null; }
    [ -d "$BLUE_DIR" ] && { echo "none" > "$BLUE_DIR/trigger" 2>/dev/null; echo "$3" > "$BLUE_DIR/brightness" 2>/dev/null; }
}

apply_color_solid() {
    [ "$1" = "$LAST_HW_COL" ] && return 0
    case "$1" in
        red)    set_raw_solid "$R_MAX" 0 0 ;;
        green)  set_raw_solid 0 "$G_MAX" 0 ;;
        blue)   set_raw_solid 0 0 "$B_MAX" ;;
        yellow) set_raw_solid "$R_MAX" "$G_MAX" 0 ;;
        cyan)   set_raw_solid 0 "$G_MAX" "$B_MAX" ;;
        violet) set_raw_solid "$R_MAX" 0 "$B_MAX" ;;
        white)  set_raw_solid "$R_MAX" "$G_MAX" "$B_MAX" ;;
        *)      set_raw_solid 0 0 0 ;;
    esac
    LAST_HW_COL="$1"
}

render_base_for_sec() {
    b_col="$1"
    b_mod="$2"
    secs="$3"
    if [ "$b_col" = "off" ] || [ "$b_mod" = "solid" ]; then
        apply_color_solid "$b_col"
        sleep_int "$secs"
    else
        # Rapid 1s On / 1s Off blink for Layer 1 states (e.g., No Internet)
        el=0
        while [ "$el" -lt "$secs" ]; do
            [ "$RELOAD_CFG" -eq 1 ] || [ "$DEV_CONN" -eq 1 ] && break
            apply_color_solid "$b_col"
            sleep_int 1
            el=$((el + 1))
            [ "$el" -ge "$secs" ] || [ "$RELOAD_CFG" -eq 1 ] || [ "$DEV_CONN" -eq 1 ] && break
            apply_color_solid "off"
            sleep_int 1
            el=$((el + 1))
        done
    fi
}

# ----------------------------------------------------------------------
# BACKGROUND PROBE WORKER (RAM-only /tmp state, cached UCI, low fork rate)
# ----------------------------------------------------------------------
probe_worker() {
    P_RELOAD=1
    P_CYCLE=0
    AG_NEXT_CHK=0
    P_AG_OFF=0
    LAST_STATE_LINE=""

    trap 'P_RELOAD=1; AG_NEXT_CHK=0' HUP

    p_load_config() {
        P_EN=$(uci -q get custom_led_configuration.settings.enabled || echo 1)
        P_OVH_TEMP=$(uci -q get custom_led_configuration.settings.overheat_temp || echo 60)
        P_PING_LIM=$(uci -q get custom_led_configuration.settings.ping_limit || echo 50)
        P_EN1=$(uci -q get custom_led_configuration.settings.ping_en1 || echo 0)
        P_T1=$(uci -q get custom_led_configuration.settings.ping_target1 || echo "")
        P_EN2=$(uci -q get custom_led_configuration.settings.ping_en2 || echo 0)
        P_T2=$(uci -q get custom_led_configuration.settings.ping_target2 || echo "")
        P_AG_COL=$(uci -q get custom_led_configuration.adguard.color || echo off)
        P_WAN_IF=$(uci -q get network.wan.device || uci -q get network.wan.ifname || echo "")

        P_T1_ACTIVE=0
        [ "$P_EN1" = "1" ] && [ -n "$P_T1" ] && [ "$P_T1" != "0" ] && P_T1_ACTIVE=1

        P_T2_ACTIVE=0
        [ "$P_EN2" = "1" ] && [ -n "$P_T2" ] && [ "$P_T2" != "0" ] && P_T2_ACTIVE=1

        [ "$P_T1_ACTIVE" -eq 0 ] && echo "Disabled" > "$PING1_FILE"
        [ "$P_T2_ACTIVE" -eq 0 ] && echo "Disabled" > "$PING2_FILE"

        P_RELOAD=0
    }

    p_check_links() {
        P_WIRED=0
        for iface in $P_WAN_IF wan eth0 eth1 lan1 lan2 lan3 lan4; do
            [ -z "$iface" ] && continue
            [ -r "/sys/class/net/$iface/carrier" ] || continue
            c=""
            read -r c < "/sys/class/net/$iface/carrier" 2>/dev/null || true
            if [ "$c" = "1" ]; then
                P_WIRED=1
                break
            fi
        done
        if [ "$P_WIRED" -eq 0 ]; then
            for netdir in /sys/class/net/*; do
                iface="${netdir##*/}"
                case "$iface" in
                    lo|wlan*|phy*|br-*|tailscale*|wg*|usb*|rndis*|wwan*|sit*|gre*|ip6tnl*) continue ;;
                esac
                [ -r "$netdir/carrier" ] || continue
                c=""
                read -r c < "$netdir/carrier" 2>/dev/null || true
                if [ "$c" = "1" ]; then
                    P_WIRED=1
                    break
                fi
            done
        fi
        P_USB=0
        for uif in usb0 rndis0; do
            [ -r "/sys/class/net/$uif/carrier" ] || continue
            c=""
            read -r c < "/sys/class/net/$uif/carrier" 2>/dev/null || true
            if [ "$c" = "1" ]; then
                P_USB=1
                break
            fi
        done
    }

    p_ping_once() {
        host="$1"
        out_f="$2"
        now=$(date +%H:%M:%S)
        out=$(ping -c 1 -W 2 "$host" 2>/dev/null || true)
        rtt_full=$(printf '%s\n' "$out" | sed -n 's/.*time=\([0-9.]*\).*/\1/p' | head -n 1)
        if [ -n "$rtt_full" ]; then
            echo "${rtt_full} ms (${now})" > "$out_f"
            rtt_int="${rtt_full%%.*}"
            [ -z "$rtt_int" ] && rtt_int=0
            echo "$rtt_int"
        else
            echo "Timeout (${now})" > "$out_f"
            echo "TIMEOUT"
        fi
    }

    while kill -0 "$MAIN_PID" 2>/dev/null; do
        [ "$P_RELOAD" -eq 1 ] && p_load_config

        if [ "$P_EN" != "1" ]; then
            sleep 5
            continue
        fi

        # 1. Zero-fork thermal check
        P_OVH=0
        max_t=0
        for z in /sys/class/thermal/thermal_zone*/temp; do
            [ -r "$z" ] || continue
            t=""
            read -r t < "$z" 2>/dev/null || true
            case "$t" in ''|*[!0-9]*) continue ;; esac
            [ "$t" -gt 1000 ] && t=$((t / 1000))
            [ "$t" -gt "$max_t" ] && max_t="$t"
        done
        [ "$max_t" -ge "$P_OVH_TEMP" ] && P_OVH=1

        # 2. Zero-fork link check + merged single-ping internet & latency probe
        p_check_links
        P_ONLINE=0
        P_BASE="unplugged"
        P_HIGH_PING=0

        if [ "$P_WIRED" -eq 0 ] && [ "$P_USB" -eq 0 ]; then
            P_BASE="unplugged"
            [ "$P_T1_ACTIVE" -eq 1 ] && echo "Offline (unplugged)" > "$PING1_FILE"
            [ "$P_T2_ACTIVE" -eq 1 ] && echo "Offline (unplugged)" > "$PING2_FILE"
        else
            r1="DISABLED"
            r2="DISABLED"

            if [ "$P_T1_ACTIVE" -eq 1 ]; then
                r1=$(p_ping_once "$P_T1" "$PING1_FILE")
                if [ "$r1" != "TIMEOUT" ]; then
                    P_ONLINE=1
                    [ "$r1" -gt "$P_PING_LIM" ] && P_HIGH_PING=1
                    if [ "$P_T2_ACTIVE" -eq 1 ] && [ $((P_CYCLE % 6)) -eq 0 ]; then
                        p_ping_once "$P_T2" "$PING2_FILE" >/dev/null
                    fi
                fi
            fi

            if [ "$P_ONLINE" -eq 0 ] && [ "$P_T2_ACTIVE" -eq 1 ]; then
                r2=$(p_ping_once "$P_T2" "$PING2_FILE")
                if [ "$r2" != "TIMEOUT" ]; then
                    P_ONLINE=1
                    [ "$r2" -gt "$P_PING_LIM" ] && P_HIGH_PING=1
                fi
            fi

            if [ "$P_ONLINE" -eq 0 ]; then
                if ping -c 1 -W 1 1.1.1.1 >/dev/null 2>&1 || ping -c 1 -W 1 8.8.8.8 >/dev/null 2>&1; then
                    P_ONLINE=1
                    if [ "$P_T1_ACTIVE" -eq 1 ] || [ "$P_T2_ACTIVE" -eq 1 ]; then
                        P_HIGH_PING=1
                    fi
                else
                    P_BASE="no_internet"
                    [ "$P_T1_ACTIVE" -eq 1 ] && echo "Offline (no internet)" > "$PING1_FILE"
                    [ "$P_T2_ACTIVE" -eq 1 ] && echo "Offline (no internet)" > "$PING2_FILE"
                fi
            fi

            if [ "$P_ONLINE" -eq 1 ]; then
                if [ "$P_USB" -eq 1 ] && { [ "$P_WIRED" -eq 0 ] || ip route get 1.1.1.1 2>/dev/null | grep -Eq 'dev (usb0|rndis0)'; }; then
                    P_BASE="usb_online"
                elif ip -4 addr show dev tailscale0 2>/dev/null | grep -q 'inet ' || ip -4 addr show type wireguard 2>/dev/null | grep -q 'inet '; then
                    P_BASE="vpn_online"
                else
                    P_BASE="lan_online"
                fi
            fi
        fi

        # 3. AdGuard Off fault-only check (every 30 min when healthy, every 15s when alerting)
        if [ "$P_AG_COL" = "off" ]; then
            P_AG_OFF=0
        else
            now_up=""
            read -r now_up _ < /proc/uptime 2>/dev/null || true
            now_sec="${now_up%%.*}"
            [ -z "$now_sec" ] && now_sec=0
            if [ "$now_sec" -ge "$AG_NEXT_CHK" ]; then
                if [ -x /etc/init.d/AdGuardHome ] || [ -x /usr/bin/AdGuardHome ] || command -v AdGuardHome >/dev/null 2>&1; then
                    if pidof AdGuardHome >/dev/null 2>&1; then
                        P_AG_OFF=0
                        AG_NEXT_CHK=$((now_sec + 1800))
                    else
                        P_AG_OFF=1
                        AG_NEXT_CHK=$((now_sec + 15))
                    fi
                else
                    P_AG_OFF=0
                    AG_NEXT_CHK=$((now_sec + 1800))
                fi
            fi
        fi

        NEW_LINE="${P_ONLINE}|${P_BASE}|${P_OVH}|${P_HIGH_PING}|${P_AG_OFF}"
        if [ "$NEW_LINE" != "$LAST_STATE_LINE" ]; then
            cat << STATE > "${STATE_FILE}.tmp"
PROBE_ONLINE=$P_ONLINE
PROBE_BASE="$P_BASE"
PROBE_OVH=$P_OVH
PROBE_HIGH_PING=$P_HIGH_PING
PROBE_AG_OFF=$P_AG_OFF
STATE
            mv -f "${STATE_FILE}.tmp" "$STATE_FILE"
            LAST_STATE_LINE="$NEW_LINE"
        fi

        P_CYCLE=$((P_CYCLE + 1))
        if [ "$P_ONLINE" -eq 1 ]; then
            sleep 10
        else
            sleep 3
        fi
    done
}

# ----------------------------------------------------------------------
# MAIN LED RENDER LOOP (5s idle sleep when steady; 1s rapid L1; 3s/1s L2)
# ----------------------------------------------------------------------
RELOAD_CFG=1

load_state_vars() {
    st="$1"
    eval "${st}_color=\$(uci -q get custom_led_configuration.${st}.color || echo off)"
    eval "${st}_mode=\$(uci -q get custom_led_configuration.${st}.mode || echo solid)"
}

load_config() {
    ENABLED=$(uci -q get custom_led_configuration.settings.enabled || echo 1)
    OVERHEAT_OVR=$(uci -q get custom_led_configuration.settings.overheat_override || echo 1)
    PING_EN1=$(uci -q get custom_led_configuration.settings.ping_en1 || echo 0)
    PING_T1=$(uci -q get custom_led_configuration.settings.ping_target1 || echo "")
    PING_EN2=$(uci -q get custom_led_configuration.settings.ping_en2 || echo 0)
    PING_T2=$(uci -q get custom_led_configuration.settings.ping_target2 || echo "")

    NIGHT_START=$(uci -q get custom_led_configuration.night.start_hour || echo 23)
    NIGHT_END=$(uci -q get custom_led_configuration.night.end_hour || echo 6)
    case "$NIGHT_START" in ''|*[!0-9]*) NIGHT_START=23 ;; esac
    case "$NIGHT_END" in ''|*[!0-9]*) NIGHT_END=6 ;; esac

    PING_ACTIVE=0
    if { [ "$PING_EN1" = "1" ] && [ -n "$PING_T1" ] && [ "$PING_T1" != "0" ]; } || \
       { [ "$PING_EN2" = "1" ] && [ -n "$PING_T2" ] && [ "$PING_T2" != "0" ]; }; then
        PING_ACTIVE=1
    fi

    for st in overheat night unplugged no_internet high_ping vpn_online lan_online usb_online adguard device_connected; do
        load_state_vars "$st"
    done

    LAST_HW_COL=""
    RELOAD_CFG=0
}

is_night_blackout() {
    [ "$night_color" = "on" ] || return 1
    hr=$(date +%H | sed 's/^0//')
    [ -z "$hr" ] && hr=0
    if [ "$NIGHT_START" -gt "$NIGHT_END" ]; then
        [ "$hr" -ge "$NIGHT_START" ] || [ "$hr" -lt "$NIGHT_END" ]
    elif [ "$NIGHT_START" -lt "$NIGHT_END" ]; then
        [ "$hr" -ge "$NIGHT_START" ] && [ "$hr" -lt "$NIGHT_END" ]
    else
        return 1
    fi
}

echo "Waiting..." > "$PING1_FILE"
echo "Waiting..." > "$PING2_FILE"
cat << INITSTATE > "$STATE_FILE"
PROBE_ONLINE=0
PROBE_BASE="unplugged"
PROBE_OVH=0
PROBE_HIGH_PING=0
PROBE_AG_OFF=0
INITSTATE

apply_color_solid "cyan"
sleep 1
apply_color_solid "violet"
sleep 1
apply_color_solid "green"
sleep 1
apply_color_solid "off"

probe_worker &
PROBE_PID=$!

DEV_CONN=0
WAIT_PID=""
sleep_int() {
    sleep "$1" &
    WAIT_PID=$!
    wait "$WAIT_PID" 2>/dev/null || true
    WAIT_PID=""
}

trap 'RELOAD_CFG=1; kill -HUP $PROBE_PID 2>/dev/null || true' HUP
trap 'DEV_CONN=1; [ -n "$WAIT_PID" ] && kill "$WAIT_PID" 2>/dev/null || true' USR1
trap 'kill $PROBE_PID 2>/dev/null || true; exit 0' TERM INT EXIT

while true; do
    [ "$RELOAD_CFG" -eq 1 ] && load_config

    if [ "$ENABLED" != "1" ]; then
        apply_color_solid "off"
        sleep 5
        continue
    fi

    PROBE_ONLINE=0
    PROBE_BASE="unplugged"
    PROBE_OVH=0
    PROBE_HIGH_PING=0
    PROBE_AG_OFF=0
    [ -r "$STATE_FILE" ] && . "$STATE_FILE" 2>/dev/null || true

    NIGHT_OFF=0
    is_night_blackout && NIGHT_OFF=1

    # MOMENTARY ALERT: Device Connected (2 blinks, respects Night Mode)
    if [ "$DEV_CONN" -eq 1 ] || [ -f /tmp/custom_led_dev_conn ]; then
        DEV_CONN=0
        rm -f /tmp/custom_led_dev_conn
        if [ "$NIGHT_OFF" -eq 0 ] && [ "$device_connected_color" != "off" ]; then
            for _i in 1 2; do
                apply_color_solid "$device_connected_color"
                sleep 1
                apply_color_solid "off"
                sleep 1
            done
            LAST_HW_COL=""
        fi
    fi

    # LAYER 1: Base Connection State & Color
    BASE_STATE="$PROBE_BASE"
    if [ "$NIGHT_OFF" -eq 1 ]; then
        BASE_STATE="night_blackout"
        BASE_COLOR="off"
        BASE_MODE="solid"
    else
        if [ "$BASE_STATE" = "usb_online" ] && [ "$usb_online_color" = "off" ]; then
            BASE_STATE="lan_online"
        elif [ "$BASE_STATE" = "vpn_online" ] && [ "$vpn_online_color" = "off" ]; then
            BASE_STATE="lan_online"
        fi
        eval "BASE_COLOR=\$${BASE_STATE}_color"
        eval "BASE_MODE=\$${BASE_STATE}_mode"
    fi

    # LAYER 2: Active Overlay Alerts (Solid overrides and Blink pulses)
    L2_SOLID_COLOR=""
    L2_BLINK_LIST=""
    L2_BLINK_COUNT=0

    if [ "$PROBE_OVH" -eq 1 ] && [ "$overheat_color" != "off" ] && { [ "$OVERHEAT_OVR" = "1" ] || [ "$NIGHT_OFF" -eq 0 ]; }; then
        if [ "$overheat_mode" = "solid" ]; then
            [ -z "$L2_SOLID_COLOR" ] && L2_SOLID_COLOR="$overheat_color"
        else
            L2_BLINK_LIST="$L2_BLINK_LIST overheat"
            L2_BLINK_COUNT=$((L2_BLINK_COUNT + 1))
        fi
    fi

    if [ "$PROBE_ONLINE" -eq 1 ] && [ "$NIGHT_OFF" -eq 0 ] && [ "$PING_ACTIVE" -eq 1 ] && [ "$PROBE_HIGH_PING" -eq 1 ] && [ "$high_ping_color" != "off" ]; then
        if [ "$high_ping_mode" = "solid" ]; then
            [ -z "$L2_SOLID_COLOR" ] && L2_SOLID_COLOR="$high_ping_color"
        else
            L2_BLINK_LIST="$L2_BLINK_LIST high_ping"
            L2_BLINK_COUNT=$((L2_BLINK_COUNT + 1))
        fi
    fi

    if [ "$NIGHT_OFF" -eq 0 ] && [ "$adguard_color" != "off" ] && [ "$PROBE_AG_OFF" -eq 1 ]; then
        if [ "$adguard_mode" = "solid" ]; then
            [ -z "$L2_SOLID_COLOR" ] && L2_SOLID_COLOR="$adguard_color"
        else
            L2_BLINK_LIST="$L2_BLINK_LIST adguard"
            L2_BLINK_COUNT=$((L2_BLINK_COUNT + 1))
        fi
    fi

    # RENDER:
    # 1. Solid Layer 2 override wins steadily if configured as Solid
    # 2. Blinking Layer 2 alerts pulse 1s every 3s over Layer 1 (staggered sequentially)
    # 3. Layer 1 alone: Solid holds steady (5s idle sleep); Blink runs rapid 1s On / 1s Off
    if [ -n "$L2_SOLID_COLOR" ]; then
        apply_color_solid "$L2_SOLID_COLOR"
        sleep_int 5
    elif [ "$L2_BLINK_COUNT" -gt 0 ]; then
        for al in $L2_BLINK_LIST; do
            [ "$RELOAD_CFG" -eq 1 ] || [ "$DEV_CONN" -eq 1 ] && break
            eval "AL_COLOR=\$${al}_color"
            render_base_for_sec "$BASE_COLOR" "$BASE_MODE" 3
            [ "$RELOAD_CFG" -eq 1 ] || [ "$DEV_CONN" -eq 1 ] && break
            apply_color_solid "$AL_COLOR"
            sleep_int 1
        done
    else
        if [ "$BASE_COLOR" = "off" ] || [ "$BASE_MODE" = "solid" ]; then
            apply_color_solid "$BASE_COLOR"
            sleep_int 5
        else
            render_base_for_sec "$BASE_COLOR" "$BASE_MODE" 4
        fi
    fi
done
DAEMON
chmod +x /usr/sbin/custom-led-configuration

    echo "[4/6] Installing procd service and DHCP hotplug trigger..."
    cat << 'INIT' > /etc/init.d/custom-led-configuration
#!/bin/sh /etc/rc.common

START=99
USE_PROCD=1

start_service() {
    procd_open_instance
    procd_set_param command /usr/sbin/custom-led-configuration
    procd_set_param respawn 3600 5 0
    procd_close_instance
}

reload_service() {
    procd_send_signal custom-led-configuration '*' HUP
}

service_triggers() {
    procd_add_reload_trigger "custom_led_configuration"
}
INIT
    chmod +x /etc/init.d/custom-led-configuration

    mkdir -p /etc/hotplug.d/dhcp
    cat << 'HOTPLUG' > /etc/hotplug.d/dhcp/90-custom-led-connect
#!/bin/sh
[ "$ACTION" = "add" ] || exit 0
touch /tmp/custom_led_dev_conn
killall -USR1 custom-led-configuration 2>/dev/null || true
HOTPLUG
    chmod +x /etc/hotplug.d/dhcp/90-custom-led-connect

    echo "[5/6] Installing LuCI web interface (System -> Custom LED Configuration)..."
    mkdir -p /www/luci-static/resources/view/system /usr/share/luci/menu.d /usr/share/rpcd/acl.d

    cat << 'MENU' > /usr/share/luci/menu.d/luci-app-custom-led-configuration.json
{
    "admin/system/custom_led_configuration": {
        "title": "Custom LED Configuration",
        "order": 59,
        "action": {
            "type": "view",
            "path": "system/custom_led_configuration"
        },
        "depends": {
            "acl": [ "luci-app-custom-led-configuration" ],
            "uci": { "custom_led_configuration": true }
        }
    },
    "admin/system/leds": {
        "depends": {
            "fs": {
                "/tmp/.hide_stock_led_menu": "file"
            }
        }
    }
}
MENU

    cat << 'ACL' > /usr/share/rpcd/acl.d/luci-app-custom-led-configuration.json
{
    "luci-app-custom-led-configuration": {
        "description": "Grant UCI and live ping readout access to Custom LED Configuration (AlphaBeastInd/JIDU_LED_CONTROL)",
        "read": {
            "uci": [ "custom_led_configuration" ],
            "file": {
                "/tmp/custom_led_ping1": [ "read" ],
                "/tmp/custom_led_ping2": [ "read" ]
            }
        },
        "write": {
            "uci": [ "custom_led_configuration" ]
        }
    }
}
ACL

    cat << 'VIEW' > /www/luci-static/resources/view/system/custom_led_configuration.js
'use strict';
'require view';
'require form';
'require uci';
'require fs';
'require poll';

/*
 * Custom LED Configuration - LuCI Web Interface
 * Author: AlphaBeastInd (https://github.com/AlphaBeastInd/JIDU_LED_CONTROL)
 * Credits: u/dapotatopapi & RandomDelta6
 */

var REPO_URL = 'https://github.com/AlphaBeastInd/JIDU_LED_CONTROL';

var STATE_META = {
    overheat:         { title: 'Overheating',                          hint: 'Layer 2 alert when router temperature exceeds limit' },
    night:            { title: 'Night Mode',                           hint: 'Scheduled sleeping hours blackout' },
    unplugged:        { title: 'Unplugged',                            hint: 'Layer 1 base when WAN and LAN cables are disconnected' },
    no_internet:      { title: 'No Internet',                          hint: 'Layer 1 base when cable is connected without internet (rapid 1s blink)' },
    high_ping:        { title: 'High Ping',                            hint: 'Layer 2 alert when enabled server latency exceeds limit' },
    vpn_online:       { title: 'Connected via Tailscale / WireGuard',  hint: 'Layer 1 base when online via WAN/LAN with Tailscale or WireGuard' },
    lan_online:       { title: 'WAN / LAN Online',                     hint: 'Layer 1 base when online via WAN or LAN Ethernet cable' },
    usb_online:       { title: 'Online via USB',                       hint: 'Layer 1 base when online via tethered USB device' },
    adguard:          { title: 'AdGuard Off',                          hint: 'Layer 2 alert when AdGuard Home stops running (checked every 30 min)' },
    device_connected: { title: 'Device Connected',                     hint: 'Momentary alert: blinks twice when a device gets a DHCP lease' }
};

var COLOR_KEYS = ['off', 'red', 'green', 'blue', 'yellow', 'cyan', 'violet', 'white'];
var COLOR_NAMES = {
    off: 'Off',
    red: 'Red',
    green: 'Green',
    blue: 'Blue',
    yellow: 'Yellow',
    cyan: 'Cyan',
    violet: 'Violet',
    white: 'White'
};

var NIGHT_STATE_KEYS = ['off', 'on'];
var NIGHT_STATE_VALS = ['Off', 'On'];

var MODE_KEYS = ['solid', 'blink'];
var MODE_NAMES = {
    solid: 'Solid',
    blink: 'Blink'
};

var ACTIVE_COLORS = ['red', 'green', 'blue', 'yellow', 'cyan', 'violet', 'white'];

var HOUR_KEYS = [];
var HOUR_VALS = [];
(function() {
    for (var h = 0; h < 24; h++) {
        HOUR_KEYS.push(String(h));
        if (h === 0) HOUR_VALS.push('12:00 AM');
        else if (h < 12) HOUR_VALS.push(h + ':00 AM');
        else if (h === 12) HOUR_VALS.push('12:00 PM');
        else HOUR_VALS.push((h - 12) + ':00 PM');
    }
})();

function wrapInlineLabel(prefix, el) {
    return E('div', { 'style': 'display:inline-flex;align-items:center;gap:4px;' }, [
        E('span', { 'style': 'font-size:11px;opacity:0.75;white-space:nowrap;' }, prefix),
        el
    ]);
}

function syncConflicts(root) {
    var rows = root.querySelectorAll('tr[data-sid]');
    if (!rows.length)
        return;

    var items = [];
    rows.forEach(function(tr) {
        var sid = tr.getAttribute('data-sid');
        if (!STATE_META[sid] || sid === 'night' || sid === 'device_connected')
            return;
        var cSel = tr.querySelector('[data-name="color"] select, select[id*=".color"]');
        var mSel = tr.querySelector('[data-name="mode"] select, select[id*=".mode"]');
        if (cSel && mSel) {
            items.push({
                sid: sid,
                label: STATE_META[sid].title,
                cSel: cSel,
                mSel: mSel
            });
        }
    });

    var used = {};
    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off' && m) {
            var key = c + ':' + m;
            if (!used[key])
                used[key] = it.label;
        }
    });

    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off') {
            var key = c + ':' + m;
            if (used[key] && used[key] !== it.label) {
                var alt = (m === 'solid') ? 'blink' : 'solid';
                if (!used[c + ':' + alt]) {
                    it.mSel.value = alt;
                    it.mSel.dispatchEvent(new Event('change', { bubbles: true }));
                }
            }
        }
    });

    used = {};
    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off' && m)
            used[c + ':' + m] = it.label;
    });

    items.forEach(function(it) {
        var curC = it.cSel.value;

        Array.prototype.forEach.call(it.cSel.options, function(opt) {
            var val = opt.value;
            if (val === 'off') {
                opt.disabled = false;
                opt.textContent = COLOR_NAMES.off;
                return;
            }
            var sOwn = used[val + ':solid'];
            var bOwn = used[val + ':blink'];
            var bothTaken = sOwn && sOwn !== it.label && bOwn && bOwn !== it.label;
            opt.disabled = !!bothTaken;
            opt.textContent = bothTaken
                ? (COLOR_NAMES[val] + ' (In use)')
                : COLOR_NAMES[val];
        });

        Array.prototype.forEach.call(it.mSel.options, function(opt) {
            var mVal = opt.value;
            var owner = (curC && curC !== 'off') ? used[curC + ':' + mVal] : null;
            var taken = owner && owner !== it.label;
            opt.disabled = !!taken;
            opt.textContent = taken
                ? (MODE_NAMES[mVal] + ' (Used by ' + owner + ')')
                : MODE_NAMES[mVal];
        });
    });
}

function updatePingBadges() {
    Promise.all([
        fs.read('/tmp/custom_led_ping1').catch(function() { return ''; }),
        fs.read('/tmp/custom_led_ping2').catch(function() { return ''; })
    ]).then(function(res) {
        var b1 = document.getElementById('custom-led-ping-badge-1');
        var b2 = document.getElementById('custom-led-ping-badge-2');
        var t1 = (res[0] || '').trim() || 'Waiting...';
        var t2 = (res[1] || '').trim() || 'Waiting...';
        if (b1) b1.textContent = 'Last Ping: ' + t1;
        if (b2) b2.textContent = 'Last Ping: ' + t2;
    });
}

return view.extend({
    load: function() {
        return Promise.all([
            uci.load('custom_led_configuration'),
            fs.read('/tmp/custom_led_ping1').catch(function() { return 'Waiting...'; }),
            fs.read('/tmp/custom_led_ping2').catch(function() { return 'Waiting...'; })
        ]);
    },

    render: function(data) {
        var initPing1 = (data[1] || '').trim() || 'Waiting...';
        var initPing2 = (data[2] || '').trim() || 'Waiting...';
        var m, s, o, i;

        m = new form.Map('custom_led_configuration', _('Custom LED Configuration'), [
            E('div', { 'style': 'margin-bottom:6px;font-weight:500;' }, [
                'Custom LED Configuration by ',
                E('a', { 'href': REPO_URL, 'target': '_blank', 'rel': 'noopener' }, 'AlphaBeastInd'),
                ' | Inspired by ',
                E('a', { 'href': 'https://www.reddit.com/user/dapotatopapi/', 'target': '_blank', 'rel': 'noopener' }, 'u/dapotatopapi'),
                ' & ',
                E('a', { 'href': 'https://github.com/RandomDelta6/Jio-Router-LED-Configuration', 'target': '_blank', 'rel': 'noopener' }, 'RandomDelta6')
            ]),
            E('div', {}, _('Customize router status light colors, Solid/Blink modes, server latency checks, and night schedule. Conflicting color and mode combinations are grayed out automatically.'))
        ]);

        s = m.section(form.NamedSection, 'settings', 'global', _('General Settings'));
        s.addremove = false;

        o = s.option(form.Flag, 'enabled', _('LED Controller'),
            _('Turn the status light controller on or off.'));
        o.rmempty = false;

        o = s.option(form.Flag, 'overheat_override', _('Overheat Alert at Night'),
            _('Still flash the Overheating warning even when Night Mode is turned on.'));
        o.rmempty = false;

        o = s.option(form.Value, 'overheat_temp', _('Overheat Limit (C)'),
            _('Trigger Overheating alert when temperature reaches this level.'));
        o.datatype = 'range(40,110)';
        o.default = '60';

        o = s.option(form.Value, 'ping_limit', _('Max Gaming Ping (ms)'),
            _('Trigger High Ping warning when latency exceeds this speed. Turning off both servers below automatically disables High Ping.'));
        o.datatype = 'range(20,500)';
        o.default = '50';

        o = s.option(form.Flag, 'ping_en1', _('Primary Server Check'),
            _('Enable or disable latency checks on Primary Server.'));
        o.default = '0';
        o.rmempty = false;

        var srv1 = s.option(form.Value, 'ping_target1', _('Primary Server'),
            _('Primary IP address or domain name (enter 0 or leave blank to disable).'));
        srv1.datatype = 'or("0",host)';
        srv1.rmempty = true;
        srv1.depends('ping_en1', '1');
        srv1.renderWidget = function(section_id, option_index, cfgvalue) {
            var widget = form.Value.prototype.renderWidget.apply(this, arguments);
            var badge = E('span', {
                'id': 'custom-led-ping-badge-1',
                'style': 'display:inline-block;padding:4px 10px;border-radius:4px;border:1px solid rgba(128,128,128,0.35);background:rgba(128,128,128,0.12);font-size:12px;font-weight:600;white-space:nowrap;'
            }, 'Last Ping: ' + initPing1);
            return E('div', {
                'style': 'display:inline-flex;align-items:center;flex-wrap:wrap;gap:8px;'
            }, [ widget, badge ]);
        };

        o = s.option(form.Flag, 'ping_en2', _('Backup Server Check'),
            _('Enable or disable latency checks on Backup Server.'));
        o.default = '0';
        o.rmempty = false;

        var srv2 = s.option(form.Value, 'ping_target2', _('Backup Server'),
            _('Backup IP address or domain name (enter 0 or leave blank to disable).'));
        srv2.datatype = 'or("0",host)';
        srv2.rmempty = true;
        srv2.depends('ping_en2', '1');
        srv2.renderWidget = function(section_id, option_index, cfgvalue) {
            var widget = form.Value.prototype.renderWidget.apply(this, arguments);
            var badge = E('span', {
                'id': 'custom-led-ping-badge-2',
                'style': 'display:inline-block;padding:4px 10px;border-radius:4px;border:1px solid rgba(128,128,128,0.35);background:rgba(128,128,128,0.12);font-size:12px;font-weight:600;white-space:nowrap;'
            }, 'Last Ping: ' + initPing2);
            return E('div', {
                'style': 'display:inline-flex;align-items:center;flex-wrap:wrap;gap:8px;'
            }, [ widget, badge ]);
        };

        s = m.section(form.TableSection, 'state', _('Status Lights'),
            _('Layer 1 states set your base connection color (rapid 1s blink when set to Blink). Layer 2 alerts pulse for 1s every 3s over your active Layer 1 color.'));
        s.anonymous = false;
        s.addremove = false;
        s.sortable = false;

        o = s.option(form.DummyValue, '_status', _('Status'));
        o.rawhtml = true;
        o.cfgvalue = function(section_id) {
            var info = STATE_META[section_id] || { title: section_id, hint: '' };
            return '<strong>' + info.title + '</strong><br><small style="opacity:0.75">' + info.hint + '</small>';
        };

        var colorOpt = s.option(form.ListValue, 'color', _('Color / State'));
        COLOR_KEYS.forEach(function(k) { colorOpt.value(k, _(COLOR_NAMES[k])); });
        colorOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var origK = this.keylist, origV = this.vallist;
            if (section_id === 'night') {
                this.keylist = NIGHT_STATE_KEYS;
                this.vallist = NIGHT_STATE_VALS;
            }
            var el = form.ListValue.prototype.renderWidget.apply(this, arguments);
            this.keylist = origK;
            this.vallist = origV;
            return el;
        };

        var modeOpt = s.option(form.ListValue, 'mode', _('Mode / Start'));
        MODE_KEYS.forEach(function(k) { modeOpt.value(k, _(MODE_NAMES[k])); });
        modeOpt.depends('color', 'on');
        ACTIVE_COLORS.forEach(function(c) {
            modeOpt.depends('color', c);
        });
        modeOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var origK = this.keylist, origV = this.vallist;
            if (section_id === 'night') {
                this.keylist = HOUR_KEYS;
                this.vallist = HOUR_VALS;
                cfgvalue = uci.get('custom_led_configuration', 'night', 'start_hour') || '23';
            }
            var el = form.ListValue.prototype.renderWidget.call(this, section_id, option_index, cfgvalue);
            this.keylist = origK;
            this.vallist = origV;
            return (section_id === 'night') ? wrapInlineLabel(_('Start:'), el) : el;
        };
        modeOpt.write = function(section_id, formvalue) {
            if (section_id === 'night') {
                uci.set('custom_led_configuration', 'night', 'start_hour', formvalue);
                uci.unset('custom_led_configuration', 'night', 'mode');
            } else {
                uci.set('custom_led_configuration', section_id, 'mode', formvalue);
            }
        };

        var endOpt = s.option(form.ListValue, 'end_hour', _('End'));
        for (i = 0; i < HOUR_KEYS.length; i++)
            endOpt.value(HOUR_KEYS[i], HOUR_VALS[i]);
        endOpt.default = '6';
        endOpt.depends('color', 'on');
        endOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var el = form.ListValue.prototype.renderWidget.apply(this, arguments);
            return wrapInlineLabel(_('End:'), el);
        };

        return m.render().then(function(node) {
            syncConflicts(node);
            node.addEventListener('change', function() {
                setTimeout(function() { syncConflicts(node); }, 0);
            });

            poll.add(updatePingBadges, 5);
            return node;
        });
    }
});
VIEW

    echo "[6/6] Saving local CLI manager, enabling sysupgrade persistence, and starting service..."
    if [ -f "$SELF_PATH" ] && [ "$SELF_PATH" != "/usr/bin/custom_led_configuration.sh" ]; then
        cp -f "$SELF_PATH" /usr/bin/custom_led_configuration.sh
        chmod +x /usr/bin/custom_led_configuration.sh
    fi

    touch /etc/sysupgrade.conf
    for path in \
        /usr/bin/custom_led_configuration.sh \
        /usr/sbin/custom-led-configuration \
        /etc/init.d/custom-led-configuration \
        /etc/config/custom_led_configuration \
        /etc/hotplug.d/dhcp/90-custom-led-connect \
        /www/luci-static/resources/view/system/custom_led_configuration.js \
        /usr/share/luci/menu.d/luci-app-custom-led-configuration.json \
        /usr/share/rpcd/acl.d/luci-app-custom-led-configuration.json
    do
        grep -Fxq "$path" /etc/sysupgrade.conf || echo "$path" >> /etc/sysupgrade.conf
    done

    touch /etc/rc.local
    sed -i '/# BEGIN CUSTOM_LED_CONFIGURATION/,/# END CUSTOM_LED_CONFIGURATION/d' /etc/rc.local
    if grep -q '^exit 0' /etc/rc.local; then
        sed -i '/^exit 0/i \
# BEGIN CUSTOM_LED_CONFIGURATION\
if [ -x /etc/init.d/custom-led-configuration ] && ! /etc/init.d/custom-led-configuration enabled 2>/dev/null; then\
    /etc/init.d/custom-led-configuration enable\
    /etc/init.d/custom-led-configuration start\
fi\
# END CUSTOM_LED_CONFIGURATION' /etc/rc.local
    else
        cat << 'RCL' >> /etc/rc.local
# BEGIN CUSTOM_LED_CONFIGURATION
if [ -x /etc/init.d/custom-led-configuration ] && ! /etc/init.d/custom-led-configuration enabled 2>/dev/null; then
    /etc/init.d/custom-led-configuration enable
    /etc/init.d/custom-led-configuration start
fi
# END CUSTOM_LED_CONFIGURATION
RCL
    fi

    /etc/init.d/custom-led-configuration enable
    /etc/init.d/custom-led-configuration restart
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache
    /etc/init.d/rpcd restart 2>/dev/null || true

    echo "================================================================"
    echo "  Installation Complete!"
    echo "  Open LuCI -> System -> Custom LED Configuration"
    echo "  Local SSH Manager: custom_led_configuration.sh"
    echo "  GitHub: https://github.com/AlphaBeastInd/JIDU_LED_CONTROL"
    echo "================================================================"
}

print_banner
CHOICE=$(printf '%s' "$1" | tr 'A-Z' 'a-z')

if [ -z "$CHOICE" ]; then
    printf "Type 'install' to install/update or 'uninstall' to remove: "
    read -r CHOICE < /dev/tty
    CHOICE=$(printf '%s' "$CHOICE" | tr -d ' \r\n' | tr 'A-Z' 'a-z')
fi

case "$CHOICE" in
    install)
        do_install
        ;;
    uninstall)
        do_uninstall
        ;;
    *)
        echo "Invalid choice. Please run again and type 'install' or 'uninstall'."
        exit 1
        ;;
esac
EOF
sh /tmp/custom_led_configuration.sh && rm -f /tmp/custom_led_configuration.sh
