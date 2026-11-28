#!/bin/sh

########################################################
# VNPT Monitor Core
# Alert / Notification Module
########################################################

. "$BASE/lib/common.sh"
. "$BASE/lib/telegram.sh"

########################################################
# STATE
########################################################

ALERT_DIR="$BASE/cache/alerts"

mkdir -p "$ALERT_DIR"

########################################################
# CONFIG
########################################################

ALARM_DELAY="${ALARM_DELAY:-3}"
RECOVERY_DELAY="${RECOVERY_DELAY:-2}"

########################################################
# HELPERS
########################################################

alert_state_file() {
    echo "$ALERT_DIR/$1.state"
}

alert_fail_count_file() {
    echo "$ALERT_DIR/$1.fail"
}

alert_ok_count_file() {
    echo "$ALERT_DIR/$1.ok"
}

########################################################
# DISPLAY
########################################################

alert_type_name() {
    case "$1" in
        INTERNET) echo "INTERNET" ;;
        PING)     echo "PING" ;;
        GATEWAY)  echo "GATEWAY" ;;
        DNS)      echo "DNS" ;;
        HTTP)     echo "HTTP" ;;
        WIFI)     echo "WIFI" ;;
        SYSTEM)   echo "HE THONG" ;;
        WAN)      echo "WAN" ;;
        UPLINK)   echo "UPLINK" ;;
        *)        echo "$1" ;;
    esac
}

alert_severity_name() {
    case "$1" in
        ERROR)   echo "NGHIEM TRONG" ;;
        WARNING) echo "CANH BAO" ;;
        INFO)    echo "THONG TIN" ;;
        *)       echo "$1" ;;
    esac
}

########################################################
# ALERT PROCESS
########################################################

alert_process() {

    local TYPE="$1"
    local STATUS="$2"
    local SEVERITY="$3"
    local MESSAGE="$4"

    [ -n "$TYPE" ] || return 1
    [ -n "$STATUS" ] || return 1
    [ -n "$MESSAGE" ] || return 1

    local STATE_FILE
    local FAIL_FILE
    local OK_FILE

    STATE_FILE="$(alert_state_file "$TYPE")"
    FAIL_FILE="$(alert_fail_count_file "$TYPE")"
    OK_FILE="$(alert_ok_count_file "$TYPE")"

    local PREVIOUS="OK"
    local FAIL_COUNT=0
    local OK_COUNT=0

    if [ -f "$STATE_FILE" ]; then
        PREVIOUS="$(cat "$STATE_FILE" 2>/dev/null)"
    fi

    if [ -f "$FAIL_FILE" ]; then
        FAIL_COUNT="$(cat "$FAIL_FILE" 2>/dev/null)"
    fi

    if [ -f "$OK_FILE" ]; then
        OK_COUNT="$(cat "$OK_FILE" 2>/dev/null)"
    fi

    case "$STATUS" in

        FAIL)

            OK_COUNT=0
            echo "$OK_COUNT" > "$OK_FILE"

            if [ "$PREVIOUS" = "FAIL" ]; then
                FAIL_COUNT=$((FAIL_COUNT + 1))
            else
                FAIL_COUNT=1
            fi

            echo "$FAIL_COUNT" > "$FAIL_FILE"
            echo "FAIL" > "$STATE_FILE"

            if [ "$FAIL_COUNT" -ge "$ALARM_DELAY" ] &&
               [ "$PREVIOUS" != "ALERTED" ]
            then

                alert_send "$TYPE" "$SEVERITY" "$MESSAGE"

                if [ "$?" -eq 0 ]; then
                    echo "ALERTED" > "$STATE_FILE"
                fi
            fi
        ;;

        OK)

            FAIL_COUNT=0
            echo "$FAIL_COUNT" > "$FAIL_FILE"

            if [ "$PREVIOUS" = "FAIL" ] ||
               [ "$PREVIOUS" = "ALERTED" ]
            then
                OK_COUNT=$((OK_COUNT + 1))
            else
                OK_COUNT=1
            fi

            echo "$OK_COUNT" > "$OK_FILE"

            if [ "$OK_COUNT" -ge "$RECOVERY_DELAY" ] &&
               [ "$PREVIOUS" = "ALERTED" ]
            then

                alert_recovery "$TYPE" "$MESSAGE"

                if [ "$?" -eq 0 ]; then
                    echo "OK" > "$STATE_FILE"
                fi

            elif [ "$PREVIOUS" != "ALERTED" ]; then

                echo "OK" > "$STATE_FILE"

            fi
        ;;

        *)
            return 1
        ;;

    esac

    return 0
}

########################################################
# SEND ALERT
########################################################

alert_send() {

    local TYPE="$1"
    local SEVERITY="$2"
    local MESSAGE="$3"

    case "$SEVERITY" in
        WARNING|ERROR)
            ;;
        *)
            return 1
            ;;
    esac

    local TYPE_NAME
    local LEVEL_NAME

    TYPE_NAME="$(alert_type_name "$TYPE")"
    LEVEL_NAME="$(alert_severity_name "$SEVERITY")"

    telegram_send "🤖 VNPT MONITOR Haivn.QNH

$LEVEL_NAME

$TYPE_NAME
$MESSAGE

⏱ Thời gian: $(timestamp)"

}

########################################################
# SEND RECOVERY
########################################################

alert_recovery() {

    local TYPE="$1"
    local MESSAGE="$2"

    local TYPE_NAME

    TYPE_NAME="$(alert_type_name "$TYPE")"

    telegram_send "🤖 VNPT MONITOR Haivn.QNH

🟢 ĐÃ KHÔI PHỤC

$TYPE_NAME
$MESSAGE

⏱ Thời gian: $(timestamp)"

}

########################################################
# SEND RECOVERY
########################################################

alert_recovery() {

    local TYPE="$1"
    local MESSAGE="$2"

    local TYPE_NAME

    TYPE_NAME="$(alert_type_name "$TYPE")"

    telegram_send "VNPT MONITOR Haivn.QNH

DA KHOI PHUC

$TYPE_NAME
$MESSAGE

Thoi gian: $(timestamp)"

}

########################################################
# TEST
########################################################

alert_test() {
    echo "Alert module: OK"
}

########################################################
# END
########################################################