
#!/bin/sh

########################################################
# VNPT Monitor Core
# UPLINK MANAGER
# LAN > WIFI
########################################################

BASE="${BASE:-${SQ_BASE:-/overlay/vnpt-monitor}}"

UPLINK_GATEWAY="${UPLINK_GATEWAY:-192.168.1.1}"

UPLINK_LAN_IF="${SQ_LAN_IF:-${UPLINK_LAN_IF:-wan}}"
UPLINK_WIFI_IF="${SQ_WIFI_IF:-${UPLINK_WIFI_IF:-phy1-sta0}}"

UPLINK_FAIL_THRESHOLD="${UPLINK_FAIL_THRESHOLD:-3}"

UPLINK_CACHE="$BASE/cache/uplink"

mkdir -p "$UPLINK_CACHE"

########################################################
# STATE
########################################################

uplink_state_file() {
    echo "$UPLINK_CACHE/$1.state"
}

uplink_fail_file() {
    echo "$UPLINK_CACHE/$1.fail"
}

uplink_read_state() {
    F="$(uplink_state_file "$1")"

    if [ -f "$F" ]; then
        cat "$F" 2>/dev/null
    else
        echo "UP"
    fi
}

uplink_write_state() {
    printf "%s" "$2" > "$(uplink_state_file "$1")"
}

uplink_read_fail() {
    F="$(uplink_fail_file "$1")"

    if [ -f "$F" ]; then
        cat "$F" 2>/dev/null
    else
        echo 0
    fi
}

uplink_write_fail() {
    printf "%s" "$2" > "$(uplink_fail_file "$1")"
}

########################################################
# COUNTER
########################################################

uplink_count_file() {
    KEY="$1"
    TYPE="$2"

    echo "$UPLINK_CACHE/${KEY}.${TYPE}_count"
}

uplink_read_count() {
    KEY="$1"
    TYPE="$2"

    F="$(uplink_count_file "$KEY" "$TYPE")"

    if [ -f "$F" ]; then
        cat "$F" 2>/dev/null
    else
        echo 0
    fi
}

uplink_write_count() {
    KEY="$1"
    TYPE="$2"
    VALUE="$3"

    printf "%s" "$VALUE" > "$(uplink_count_file "$KEY" "$TYPE")"
}

uplink_increment_count() {
    KEY="$1"
    TYPE="$2"

    CURRENT="$(uplink_read_count "$KEY" "$TYPE")"

    case "$CURRENT" in
        ''|*[!0-9]*)
            CURRENT=0
            ;;
    esac

    CURRENT=$((CURRENT + 1))

    uplink_write_count "$KEY" "$TYPE" "$CURRENT"
}

########################################################
# WIFI INTERFACE
# Prefer actual WWAN L3 device from ubus.
########################################################

uplink_wifi_iface() {

    IFACE="$(
        ubus call network.interface.wwan status 2>/dev/null |
        jsonfilter -e '@.l3_device' 2>/dev/null
    )"

    if [ -z "$IFACE" ]; then
        IFACE="${SQ_WIFI_IF:-$UPLINK_WIFI_IF}"
    fi

    printf "%s" "$IFACE"
}

########################################################
# GET GATEWAY BY INTERFACE
########################################################

uplink_get_gateway() {

    IFACE="$1"

    [ -n "$IFACE" ] || return 1

    ip -4 route show default 2>/dev/null |
    awk -v iface="$IFACE" '
        $1 == "default" {
            dev = ""
            gateway = ""

            for (i = 1; i <= NF; i++) {
                if ($i == "dev") {
                    dev = $(i + 1)
                }

                if ($i == "via") {
                    gateway = $(i + 1)
                }
            }

            if (dev == iface && gateway != "") {
                print gateway
                exit
            }
        }
    '
}

########################################################
# PING
########################################################

uplink_ping() {

    IFACE="$1"

    [ -n "$IFACE" ] || return 1

    GW="$(uplink_get_gateway "$IFACE")"

    [ -n "$GW" ] || return 1

    ping \
        -I "$IFACE" \
        -c 1 \
        -W 2 \
        "$GW" \
        >/dev/null 2>&1
}

########################################################
# TELEGRAM
########################################################

uplink_notify_down() {

    NAME="$1"
    IFACE="$2"

    GW="$(uplink_get_gateway "$IFACE")"
    [ -n "$GW" ] || GW="UNKNOWN"

    MESSAGE="UPLINK DOWN: $NAME | IF=$IFACE | GW=$GW"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MESSAGE"
    elif command -v telegram_notify >/dev/null 2>&1
    then
        telegram_notify "$MESSAGE"
    fi
}

uplink_notify_recovery() {

    NAME="$1"
    IFACE="$2"

    GW="$(uplink_get_gateway "$IFACE")"
    [ -n "$GW" ] || GW="UNKNOWN"

    MESSAGE="UPLINK RECOVERED: $NAME | IF=$IFACE | GW=$GW"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MESSAGE"
    elif command -v telegram_notify >/dev/null 2>&1
    then
        telegram_notify "$MESSAGE"
    fi
}

########################################################
# CHECK UPLINK STATE
########################################################

uplink_check() {

    NAME="$1"
    IFACE="$2"
    KEY="$3"

    CURRENT="$(uplink_read_state "$KEY")"
    FAIL="$(uplink_read_fail "$KEY")"

    case "$FAIL" in
        ''|*[!0-9]*)
            FAIL=0
            ;;
    esac

    if uplink_ping "$IFACE"
    then

        uplink_write_fail "$KEY" 0

        if [ "$CURRENT" = "DOWN" ]
        then

            uplink_write_state "$KEY" "UP"

            uplink_increment_count "$KEY" "up"

            event_add \
                "UPLINK" \
                "INFO" \
                "RECOVERED" \
                "$NAME uplink $IFACE da khoi phuc" || true

            uplink_notify_recovery "$NAME" "$IFACE"

        else

            uplink_write_state "$KEY" "UP"

        fi

        return 0
    fi

    FAIL=$((FAIL + 1))

    uplink_write_fail "$KEY" "$FAIL"

    if [ "$CURRENT" != "DOWN" ] &&
       [ "$FAIL" -ge "$UPLINK_FAIL_THRESHOLD" ]
    then

        uplink_write_state "$KEY" "DOWN"

        uplink_increment_count "$KEY" "down"

        event_add \
            "UPLINK" \
            "ERROR" \
            "ACTIVE" \
            "$NAME uplink $IFACE bi mat ket noi" || true

        uplink_notify_down "$NAME" "$IFACE"
    fi

    return 1
}

########################################################
# SERVICE UPLINK PROBE
########################################################

uplink_probe_service() {

    IFACE="$1"
    TARGET="${SQ_PING_TARGET:-1.1.1.1}"
    TIMEOUT="${SQ_PING_TIMEOUT:-2}"

    [ -n "$IFACE" ] || return 1

    ip link show "$IFACE" >/dev/null 2>&1 || return 1

    ip -4 addr show dev "$IFACE" 2>/dev/null |
        grep -q 'inet ' || return 1

    ping \
        -I "$IFACE" \
        -c 1 \
        -W "$TIMEOUT" \
        "$TARGET" >/dev/null 2>&1
}

########################################################
# SERVICE UPLINK SELECTOR
#
# 1. Prefer LAN.
# 2. Fallback to actual WWAN WiFi interface.
# 3. Return NONE if both fail.
########################################################

get_service_uplink() {

    LAN_IF="${SQ_LAN_IF:-$UPLINK_LAN_IF}"

    WIFI_IF="$(uplink_wifi_iface)"

    if uplink_probe_service "$LAN_IF"; then
        printf "%s\n" "$LAN_IF"
        return 0
    fi

    if uplink_probe_service "$WIFI_IF"; then
        printf "%s\n" "$WIFI_IF"
        return 0
    fi

    printf "NONE\n"
    return 1
}

########################################################
# COLLECT UPLINK STATUS
########################################################

uplink_collect() {

    UPLINK_LAN_STATUS="UP"
    UPLINK_WIFI_STATUS="UP"

    ####################################################
    # LAN
    ####################################################

    uplink_check \
        "LAN" \
        "$UPLINK_LAN_IF" \
        "lan"

    [ "$?" -eq 0 ] || UPLINK_LAN_STATUS="DOWN"

    ####################################################
    # WIFI
    ####################################################

    UPLINK_WIFI_IF="$(uplink_wifi_iface)"

    if [ -n "$UPLINK_WIFI_IF" ]; then

        uplink_check \
            "WIFI" \
            "$UPLINK_WIFI_IF" \
            "wifi"

        [ "$?" -eq 0 ] || UPLINK_WIFI_STATUS="DOWN"

    else

        UPLINK_WIFI_STATUS="DOWN"

    fi
}
