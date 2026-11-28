#!/bin/sh

########################################################
# VNPT Monitor Core
# uplink.sh
########################################################

UPLINK_GATEWAY="${UPLINK_GATEWAY:-192.168.1.1}"

UPLINK_LAN_IF="${UPLINK_LAN_IF:-wan}"
UPLINK_WIFI_IF="${UPLINK_WIFI_IF:-phy0-sta0}"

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
    uplink_count_file() {
    echo "$UPLINK_CACHE/$1.$2_count"
}

uplink_read_count() {
    F="$(uplink_count_file "$1" "$2")"

    if [ -f "$F" ]; then
        cat "$F" 2>/dev/null
    else
        echo 0
    fi
}

uplink_write_count() {
    printf "%s" "$3" > "$(uplink_count_file "$1" "$2")"
}

uplink_increment_count() {
    KEY="$1"
    TYPE="$2"

    COUNT="$(uplink_read_count "$KEY" "$TYPE")"

    case "$COUNT" in
        ''|*[!0-9]*)
            COUNT=0
            ;;
    esac

    COUNT=$((COUNT + 1))

    uplink_write_count "$KEY" "$TYPE" "$COUNT"
}
    printf "%s" "$2" > "$(uplink_fail_file "$1")"
}

########################################################
# PING
########################################################

uplink_ping() {
    IFACE="$1"

    [ -n "$IFACE" ] || return 1

    ping -I "$IFACE" -c 1 -W 2 "$UPLINK_GATEWAY" \
        >/dev/null 2>&1
}

########################################################
# TELEGRAM
########################################################

uplink_notify_down() {
    NAME="$1"
    IFACE="$2"

    MESSAGE="UPLINK DOWN: $NAME | IF=$IFACE | GW=$UPLINK_GATEWAY"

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

    MESSAGE="UPLINK RECOVERED: $NAME | IF=$IFACE | GW=$UPLINK_GATEWAY"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MESSAGE"
    elif command -v telegram_notify >/dev/null 2>&1
    then
        telegram_notify "$MESSAGE"
    fi
}

########################################################
# CHECK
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
                "$NAME uplink $IFACE đã khôi phục" || true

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
            "$NAME uplink $IFACE bị mất kết nối" || true

        uplink_notify_down "$NAME" "$IFACE"
    fi

    return 1
}

########################################################
# COLLECT
########################################################

uplink_collect() {

    UPLINK_LAN_STATUS="UP"
    UPLINK_WIFI_STATUS="UP"

    uplink_check \
        "LAN" \
        "$UPLINK_LAN_IF" \
        "lan"

    [ "$?" -eq 0 ] || UPLINK_LAN_STATUS="DOWN"

    uplink_check \
        "WIFI" \
        "$UPLINK_WIFI_IF" \
        "wifi"

    [ "$?" -eq 0 ] || UPLINK_WIFI_STATUS="DOWN"
}
