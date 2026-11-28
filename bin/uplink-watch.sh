#!/bin/sh

########################################################
# VNPT Monitor Core
# Uplink Watcher
# WiFi/ONT stability monitor
#
# Detection:
#   interval      = 2s
#   fail threshold= 2
#
# Features:
#   DOWN / RECOVERED
#   DOWN duration
#   consecutive failures
#   glitch counter
#   DOWN / RECOVERED counters
#   total downtime
#   Telegram detailed notification
########################################################

BASE="/overlay/vnpt-monitor"

[ -f "$BASE/config/monitor.conf" ] && . "$BASE/config/monitor.conf"
[ -f "$BASE/lib/common.sh" ] && . "$BASE/lib/common.sh"
[ -f "$BASE/lib/events.sh" ] && . "$BASE/lib/events.sh"
[ -f "$BASE/lib/telegram.sh" ] && . "$BASE/lib/telegram.sh"

IFACE="${UPLINK_WIFI_IF:-phy1-sta0}"
GATEWAY="${UPLINK_GATEWAY:-192.168.1.1}"

# Keep sensitive WiFi detection
INTERVAL=2
PING_TIMEOUT=1
FAIL_THRESHOLD=2


CACHE="$BASE/cache/uplink"
LOGFILE="$BASE/log/uplink-watch.log"

STATE_FILE="$CACHE/wifi-watch.state"
FAIL_FILE="$CACHE/wifi-watch.fail"

DOWN_START_FILE="$CACHE/wifi-watch.down_start"
DOWN_COUNT_FILE="$CACHE/wifi-watch.down_count"
RECOVERY_COUNT_FILE="$CACHE/wifi-watch.recovery_count"
GLITCH_COUNT_FILE="$CACHE/wifi-watch.glitch_count"
TOTAL_DOWN_FILE="$CACHE/wifi-watch.total_down"

mkdir -p "$CACHE" "$BASE/log"

[ -f "$STATE_FILE" ] || printf '%s' "UP" > "$STATE_FILE"
[ -f "$FAIL_FILE" ] || printf '%s' "0" > "$FAIL_FILE"
[ -f "$DOWN_COUNT_FILE" ] || printf '%s' "0" > "$DOWN_COUNT_FILE"
[ -f "$RECOVERY_COUNT_FILE" ] || printf '%s' "0" > "$RECOVERY_COUNT_FILE"
[ -f "$GLITCH_COUNT_FILE" ] || printf '%s' "0" > "$GLITCH_COUNT_FILE"
[ -f "$TOTAL_DOWN_FILE" ] || printf '%s' "0" > "$TOTAL_DOWN_FILE"

read_state() {
    cat "$STATE_FILE" 2>/dev/null
}

read_fail() {
    F="$(cat "$FAIL_FILE" 2>/dev/null)"

    case "$F" in
        ''|*[!0-9]*) echo 0 ;;
        *) echo "$F" ;;
    esac
}

read_number() {
    F="$(cat "$1" 2>/dev/null)"

    case "$F" in
        ''|*[!0-9]*) echo 0 ;;
        *) echo "$F" ;;
    esac
}

write_state() {
    printf '%s' "$1" > "$STATE_FILE"
}

write_fail() {
    printf '%s' "$1" > "$FAIL_FILE"
}

write_number() {
    printf '%s' "$2" > "$1"
}

increment_file() {
    FILE="$1"
    VALUE="$(read_number "$FILE")"
    VALUE=$((VALUE + 1))
    write_number "$FILE" "$VALUE"
    echo "$VALUE"
}

format_duration() {

    SECONDS="$1"

    case "$SECONDS" in
        ''|*[!0-9]*) SECONDS=0 ;;
    esac

    DAYS=$((SECONDS / 86400))
    HOURS=$(((SECONDS % 86400) / 3600))
    MINUTES=$(((SECONDS % 3600) / 60))
    SECS=$((SECONDS % 60))

    if [ "$DAYS" -gt 0 ]
    then
        echo "${DAYS}d ${HOURS}h ${MINUTES}m ${SECS}s"
    elif [ "$HOURS" -gt 0 ]
    then
        echo "${HOURS}h ${MINUTES}m ${SECS}s"
    elif [ "$MINUTES" -gt 0 ]
    then
        echo "${MINUTES}m ${SECS}s"
    else
        echo "${SECS}s"
    fi
}

notify_down() {

    FAIL="$1"
    NOW="$(date '+%F %T')"
    COUNT="$(read_number "$DOWN_COUNT_FILE")"

    MSG="WIFI-WATCH DOWN

Time: $NOW
IF: $IFACE
GW: $GATEWAY
Consecutive FAIL: $FAIL
DOWN events: $COUNT"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MSG"
    fi
}

notify_recovery() {

    DURATION="$1"
    FAIL="$2"

    NOW="$(date '+%F %T')"
    COUNT="$(read_number "$RECOVERY_COUNT_FILE")"
    TOTAL="$(read_number "$TOTAL_DOWN_FILE")"

    MSG="WIFI-WATCH RECOVERED

Time: $NOW
IF: $IFACE
GW: $GATEWAY
DOWN time: $(format_duration "$DURATION")
Consecutive FAIL: $FAIL
RECOVERED events: $COUNT
Total downtime: $(format_duration "$TOTAL")"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MSG"
    fi
}

notify_glitch() {

    FAIL="$1"
    COUNT="$(read_number "$GLITCH_COUNT_FILE")"
    NOW="$(date '+%F %T')"

    MSG="WIFI-WATCH GLITCH

Time: $NOW
IF: $IFACE
GW: $GATEWAY
FAIL: $FAIL
Glitch events: $COUNT"

    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MSG"
    fi

    log_watch "$MSG"
    if command -v telegram_send >/dev/null 2>&1
    then
        telegram_send "$MSG"
    fi
}

check_wifi() {

    ping \
        -I "$IFACE" \
        -c 1 \
        -W "$PING_TIMEOUT" \
        "$GATEWAY" \
        >/dev/null 2>&1
}

log_watch \
    "START iface=$IFACE gateway=$GATEWAY interval=${INTERVAL}s threshold=$FAIL_THRESHOLD"

while true
do

    STATE="$(read_state)"
    FAIL="$(read_fail)"

    if check_wifi
    then

        ################################################
        # RECOVERY / GLITCH
        ################################################

        if [ "$FAIL" -gt 0 ]
        then

            if [ "$STATE" = "DOWN" ]
            then

                NOW_EPOCH="$(date +%s)"
                DOWN_START="$(cat "$DOWN_START_FILE" 2>/dev/null)"

                case "$DOWN_START" in
                    ''|*[!0-9]*)
                        DURATION=0
                        ;;
                    *)
                        DURATION=$((NOW_EPOCH - DOWN_START))

                        [ "$DURATION" -lt 0 ] && DURATION=0
                        ;;
                esac

                TOTAL="$(read_number "$TOTAL_DOWN_FILE")"
                TOTAL=$((TOTAL + DURATION))

                write_number "$TOTAL_DOWN_FILE" "$TOTAL"

                RECOVERY_COUNT="$(increment_file "$RECOVERY_COUNT_FILE")"

                write_state "UP"
                write_fail 0
                rm -f "$DOWN_START_FILE"

                event_add \
                    "UPLINK" \
                    "INFO" \
                    "RECOVERED" \
                    "WIFI uplink $IFACE đã khôi phục sau $(format_duration "$DURATION")" || true

                notify_recovery \
                    "$DURATION" \
                    "$FAIL"

                log_watch \
                    "RECOVERED after $FAIL consecutive failures duration=${DURATION}s total_down=${TOTAL}s recovery_count=${RECOVERY_COUNT}"

            else

                GLITCH_COUNT="$(increment_file "$GLITCH_COUNT_FILE")"

                write_fail 0

                notify_glitch "$FAIL"

                log_watch \
                    "GLITCH recovered after $FAIL failure(s), glitch_count=$GLITCH_COUNT"

            fi

        else

            write_state "UP"
            write_fail 0

        fi

    else

        ################################################
        # DOWN DETECTION
        ################################################

        FAIL=$((FAIL + 1))

        write_fail "$FAIL"

        log_watch "FAIL #$FAIL"

        if [ "$FAIL" -ge "$FAIL_THRESHOLD" ] &&
           [ "$STATE" != "DOWN" ]
        then

            NOW_EPOCH="$(date +%s)"

            printf '%s' "$NOW_EPOCH" > "$DOWN_START_FILE"

            DOWN_COUNT="$(increment_file "$DOWN_COUNT_FILE")"

            write_state "DOWN"

            event_add \
                "UPLINK" \
                "ERROR" \
                "ACTIVE" \
                "WIFI uplink $IFACE bị mất kết nối" || true

            notify_down "$FAIL"

            log_watch \
                "DOWN threshold reached: $FAIL down_count=$DOWN_COUNT start=$NOW_EPOCH"

        fi

    fi

    sleep "$INTERVAL"

done
