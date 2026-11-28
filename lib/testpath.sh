#!/bin/sh

########################################################
# VNPT Monitor Core
# Test Path Manager - Phase A
# POSIX sh / BusyBox ash
########################################################

TESTPATH_BASE="${BASE:-/overlay/vnpt-monitor}"
TESTPATH_CONFIG="$TESTPATH_BASE/config/testpath.conf"

########################################################
# LOAD CONFIGURATION
########################################################

testpath_load() {

    [ -f "$TESTPATH_CONFIG" ] || return 1

    . "$TESTPATH_CONFIG"

    TESTPATH_MODE="${TESTPATH_MODE:-AUTO}"
    TESTPATH_LAN_IF="${TESTPATH_LAN_IF:-wan}"
    TESTPATH_WIFI_IF="${TESTPATH_WIFI_IF:-phy0-sta0}"
    TESTPATH_PROBE_URL="${TESTPATH_PROBE_URL:-https://www.google.com/generate_204}"
    TESTPATH_CONNECT_TIMEOUT="${TESTPATH_CONNECT_TIMEOUT:-4}"
    TESTPATH_MAX_TIME="${TESTPATH_MAX_TIME:-8}"

    case "$TESTPATH_MODE" in
        LAN|WIFI5G|AUTO) ;;
        *) return 1 ;;
    esac

    return 0
}

########################################################
# GET ACTUAL WIFI INTERFACE
########################################################

testpath_wifi_iface() {

    TP_IFACE="$(
        ubus call network.interface.wwan status 2>/dev/null |
        jsonfilter -e '@.l3_device' 2>/dev/null
    )"

    if [ -n "$TP_IFACE" ]; then
        printf '%s\n' "$TP_IFACE"
    else
        printf '%s\n' "$TESTPATH_WIFI_IF"
    fi
}

########################################################
# CHECK INTERFACE
########################################################

testpath_iface_ready() {

    TP_IFACE="$1"

    [ -n "$TP_IFACE" ] || return 1

    ip link show dev "$TP_IFACE" >/dev/null 2>&1 || return 1

    ip -4 addr show dev "$TP_IFACE" 2>/dev/null |
        grep -q 'inet ' || return 1

    return 0
}

########################################################
# HTTPS PROBE BOUND TO INTERFACE
########################################################

testpath_probe() {

    TP_IFACE="$1"

    testpath_iface_ready "$TP_IFACE" || return 1

    TESTPATH_PROBE_HTTP="$(
        curl -4 -sS \
            --interface "$TP_IFACE" \
            --connect-timeout "$TESTPATH_CONNECT_TIMEOUT" \
            --max-time "$TESTPATH_MAX_TIME" \
            -o /dev/null \
            -w '%{http_code}' \
            "$TESTPATH_PROBE_URL" 2>/dev/null
    )"

    case "$TESTPATH_PROBE_HTTP" in
        2[0-9][0-9]|3[0-9][0-9])
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

########################################################
# SELECT TEST PATH ONCE PER RUN
########################################################

testpath_select() {

    TP_REQUESTED_MODE="$1"

    testpath_load || {
        TESTPATH_SELECTED_MODE="INVALID"
        TESTPATH_ACTIVE_PATH="NONE"
        TESTPATH_ACTIVE_IFACE="NONE"
        TESTPATH_FALLBACK=0
        TESTPATH_STATUS="CONFIG_ERROR"
        return 1
    }

    if [ -n "$TP_REQUESTED_MODE" ]; then
        TESTPATH_MODE="$TP_REQUESTED_MODE"
    fi

    case "$TESTPATH_MODE" in
        LAN|WIFI5G|AUTO) ;;
        *)
            TESTPATH_SELECTED_MODE="INVALID"
            TESTPATH_ACTIVE_PATH="NONE"
            TESTPATH_ACTIVE_IFACE="NONE"
            TESTPATH_FALLBACK=0
            TESTPATH_STATUS="CONFIG_ERROR"
            return 1
            ;;
    esac

    TESTPATH_SELECTED_MODE="$TESTPATH_MODE"
    TESTPATH_ACTIVE_PATH="NONE"
    TESTPATH_ACTIVE_IFACE="NONE"
    TESTPATH_FALLBACK=0
    TESTPATH_STATUS="DOWN"
    TESTPATH_PROBE_HTTP=""

    case "$TESTPATH_MODE" in
        LAN)
            if testpath_probe "$TESTPATH_LAN_IF"; then
                TESTPATH_ACTIVE_PATH="LAN"
                TESTPATH_ACTIVE_IFACE="$TESTPATH_LAN_IF"
                TESTPATH_STATUS="UP"
                return 0
            fi
            ;;
        WIFI5G)
            TP_WIFI_IF="$(testpath_wifi_iface)"
            if testpath_probe "$TP_WIFI_IF"; then
                TESTPATH_ACTIVE_PATH="WIFI5G"
                TESTPATH_ACTIVE_IFACE="$TP_WIFI_IF"
                TESTPATH_STATUS="UP"
                return 0
            fi
            ;;
        AUTO)
            if testpath_probe "$TESTPATH_LAN_IF"; then
                TESTPATH_ACTIVE_PATH="LAN"
                TESTPATH_ACTIVE_IFACE="$TESTPATH_LAN_IF"
                TESTPATH_STATUS="UP"
                return 0
            fi
            TP_WIFI_IF="$(testpath_wifi_iface)"
            if testpath_probe "$TP_WIFI_IF"; then
                TESTPATH_ACTIVE_PATH="WIFI5G"
                TESTPATH_ACTIVE_IFACE="$TP_WIFI_IF"
                TESTPATH_FALLBACK=1
                TESTPATH_STATUS="UP"
                return 0
            fi
            ;;
    esac

    return 1
}

########################################################
# DISPLAY STATUS
########################################################

testpath_status() {

    testpath_select
    TP_RESULT=$?

    echo "Test Path Manager"
    echo "-------------------------"
    echo "Selected mode : $TESTPATH_SELECTED_MODE"
    echo "Active path   : $TESTPATH_ACTIVE_PATH"
    echo "Interface     : $TESTPATH_ACTIVE_IFACE"
    echo "Status        : $TESTPATH_STATUS"
    echo "Fallback      : $TESTPATH_FALLBACK"
    echo "HTTP probe    : ${TESTPATH_PROBE_HTTP:-N/A}"

    return "$TP_RESULT"
}
