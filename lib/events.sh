#!/bin/sh

########################################################
# VNPT Monitor Core
# Event Engine
# UTF-8 / Vietnamese
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# PATH
########################################################

EVENTS_DIR="$BASE/history"
EVENTS_FILE="$EVENTS_DIR/events.log"

########################################################
# EVENT ADD
########################################################

event_add() {

    [ "$#" -eq 4 ] || return 1

    event_type="$1"
    event_severity="$2"
    event_status="$3"
    event_message="$4"

    case "$event_type" in
        INTERNET|PING|GATEWAY|DNS|HTTP|WIFI|SYSTEM|UPLINK|TEST_PATH)
            ;;
        *)
            return 1
            ;;
    esac

    case "$event_severity" in
        INFO|WARNING|ERROR)
            ;;
        *)
            return 1
            ;;
    esac

    case "$event_status" in
        ACTIVE|RECOVERED)
            ;;
        *)
            return 1
            ;;
    esac

    [ -n "$event_message" ] || return 1

    ensure_dir "$EVENTS_DIR" || return 1

    event_time=$(timestamp)
    event_epoch=$(epoch)

    printf '{"timestamp":"%s","epoch":%s,"type":"%s","severity":"%s","status":"%s","message":"%s"}\n' \
        "$(safe_string "$event_time")" \
        "$(safe_number "$event_epoch")" \
        "$(safe_string "$event_type")" \
        "$(safe_string "$event_severity")" \
        "$(safe_string "$event_status")" \
        "$(safe_string "$event_message")" >> "$EVENTS_FILE"
}

########################################################
# STATE CHECK
########################################################

event_state_check() {

    [ "$#" -eq 3 ] || return 1

    state_type="$1"
    current_status="$2"
    state_message="$3"

    case "$state_type" in
        INTERNET)
            state_name="internet"
            ;;
        PING)
            state_name="ping"
            ;;
        GATEWAY)
            state_name="gateway"
            ;;
        DNS)
            state_name="dns"
            ;;
        HTTP)
            state_name="http"
            ;;
        WIFI)
            state_name="wifi"
            ;;
        SYSTEM)
            state_name="system"
            ;;
        *)
            return 1
            ;;
    esac

    case "$current_status" in
        OK|FAIL|UNKNOWN)
            ;;
        *)
            return 1
            ;;
    esac

    [ -n "$state_message" ] || return 1

    ensure_dir "$CACHE" || return 1

    state_file="$CACHE/event_${state_name}.state"
    previous_status="UNKNOWN"

    if [ -f "$state_file" ]; then
        previous_status=$(cat "$state_file" 2>/dev/null)

        case "$previous_status" in
            OK|FAIL|UNKNOWN)
                ;;
            *)
                previous_status="UNKNOWN"
                ;;
        esac
    fi

    ####################################################
    # FAILURE
    ####################################################

    if [ "$previous_status" = "OK" ] &&
       [ "$current_status" = "FAIL" ]; then

        event_add \
            "$state_type" \
            "ERROR" \
            "ACTIVE" \
            "$state_message" || return 1
    fi

    ####################################################
    # RECOVERY
    ####################################################

    if [ "$previous_status" = "FAIL" ] &&
       [ "$current_status" = "OK" ]; then

        event_add \
            "$state_type" \
            "INFO" \
            "RECOVERED" \
            "$state_message" || return 1
    fi

    printf '%s\n' "$current_status" > "$state_file"
}

########################################################
# VIETNAMESE EVENT MESSAGE
########################################################

event_message() {

    TYPE="$1"

    case "$TYPE" in

        INTERNET)
            echo "Kết nối Internet bị gián đoạn"
            ;;

        PING)
            echo "Ping 1.1.1.1 thất bại"
            ;;

        GATEWAY)
            if [ -n "$2" ]; then
                echo "Gateway $2 không phản hồi"
            else
                echo "Gateway không phản hồi"
            fi
            ;;

        DNS)
            echo "Kiểm tra DNS thất bại"
            ;;

        HTTP)
            echo "Kiểm tra HTTP thất bại"
            ;;

        WIFI)
            echo "Kết nối WiFi bị gián đoạn"
            ;;

        SYSTEM)
            echo "Hệ thống phát hiện bất thường"
            ;;

        *)
            echo "Phát hiện sự kiện bất thường"
            ;;
    esac
}

########################################################
# EVENT SEVERITY DISPLAY
########################################################

event_severity_vi() {

    case "$1" in
        ERROR)
            echo "NGHI�M TR?NG"
            ;;
        WARNING)
            echo "C?NH B�O"
            ;;
        INFO)
            echo "KH�I PH?C"
            ;;
        *)
            echo "TH�NG TIN"
            ;;
    esac
}

########################################################
# EVENT STATUS DISPLAY
########################################################

event_status_vi() {

    case "$1" in
        ACTIVE)
            echo "�ANG X?Y RA"
            ;;
        RECOVERED)
            echo "�� KH�I PH?C"
            ;;
        *)
            echo "$1"
            ;;
    esac
}

########################################################
# LIST EVENTS
########################################################

event_list() {

    [ -f "$EVENTS_FILE" ] || return 0

    cat "$EVENTS_FILE"
}

########################################################
# CLEAR EVENTS
########################################################

event_clear() {

    ensure_dir "$EVENTS_DIR" || return 1

    : > "$EVENTS_FILE"
}

########################################################
# SELF TEST
########################################################

event_test() {

    echo "===== EVENT TEST ====="

    echo "Message:"
    event_message WIFI

    echo
    echo "Severity:"
    event_severity_vi ERROR
    event_severity_vi WARNING
    event_severity_vi INFO

    echo
    echo "Status:"
    event_status_vi ACTIVE
    event_status_vi RECOVERED
}

########################################################
# SERVICE TEST PATH EVENTS - B1.3.2
########################################################

service_test_path_event_check() {

    ST_JSON="$CACHE/service-quality.json"
    ST_EVENT_STATE="$CACHE/service-test-path.state"
    ST_EVENT_TMP="${ST_EVENT_STATE}.tmp"

    [ -f "$ST_JSON" ] || return 0
    command -v jsonfilter >/dev/null 2>&1 || return 1

    ST_EVENT_TS=$(jsonfilter -i "$ST_JSON" -e '@.timestamp' 2>/dev/null)
    ST_EVENT_MODE=$(jsonfilter -i "$ST_JSON" -e '@.test_path.selected_mode' 2>/dev/null)
    ST_EVENT_PATH=$(jsonfilter -i "$ST_JSON" -e '@.test_path.active_path' 2>/dev/null)
    ST_EVENT_IFACE=$(jsonfilter -i "$ST_JSON" -e '@.test_path.active_interface' 2>/dev/null)
    ST_EVENT_STATUS=$(jsonfilter -i "$ST_JSON" -e '@.test_path.status' 2>/dev/null)
    ST_SOURCE_STATUS="$ST_EVENT_STATUS"

    [ -n "$ST_EVENT_TS" ] || return 1

    case "$ST_EVENT_MODE" in
        LAN|WIFI5G|AUTO) ;;
        *) return 1 ;;
    esac

    case "$ST_EVENT_STATUS" in
        UP)
            case "$ST_EVENT_PATH" in
                LAN|WIFI5G) ;;
                *) return 1 ;;
            esac
            [ -n "$ST_EVENT_IFACE" ] || return 1
            ;;
        DOWN|CONFIG_ERROR)
            ST_EVENT_PATH="NONE"
            ST_EVENT_IFACE="NONE"
            ;;
        *)
            return 1
            ;;
    esac

    # Prevent duplicate processing.
    if [ -f "$ST_EVENT_STATE" ]; then
        ST_PREVIOUS_TS=$(sed -n '1p' "$ST_EVENT_STATE")
        [ "$ST_EVENT_TS" = "$ST_PREVIOUS_TS" ] && return 0

        ST_PREVIOUS=$(sed -n '2p' "$ST_EVENT_STATE")
    else
        ST_PREVIOUS=""
    fi

    ST_CURRENT="${ST_EVENT_PATH}|${ST_EVENT_IFACE}|${ST_EVENT_STATUS}"

    # First result: initialize baseline without creating an event.
    if [ -z "$ST_PREVIOUS" ]; then
        {
            printf '%s\n' "$ST_EVENT_TS"
            printf '%s\n' "$ST_CURRENT"
        } > "$ST_EVENT_TMP" || return 1

        mv "$ST_EVENT_TMP" "$ST_EVENT_STATE" || return 1
        return 0
    fi

    [ "$ST_CURRENT" = "$ST_PREVIOUS" ] && {
        {
            printf '%s\n' "$ST_EVENT_TS"
            printf '%s\n' "$ST_CURRENT"
        } > "$ST_EVENT_TMP" || return 1

        mv "$ST_EVENT_TMP" "$ST_EVENT_STATE" || return 1
        return 0
    }

    ST_PREV_PATH="${ST_PREVIOUS%%|*}"
    ST_PREV_REST="${ST_PREVIOUS#*|}"
    ST_PREV_IFACE="${ST_PREV_REST%%|*}"

    ST_SEVERITY="INFO"
    ST_EVENT_STATUS="ACTIVE"
    ST_MESSAGE=""

    case "$ST_EVENT_PATH" in
        NONE)
            ST_SEVERITY="WARNING"

            if [ "$ST_SOURCE_STATUS" = "CONFIG_ERROR" ]; then
                ST_MESSAGE="Test Path gặp lỗi cấu hình"
            else
                ST_MESSAGE="Test Path mất kết nối"
            fi
            ;;
        LAN)
            if [ "$ST_PREV_PATH" = "WIFI5G" ]; then
                ST_MESSAGE="Test Path chuyển từ WiFi sang LAN"
            elif [ "$ST_PREV_PATH" = "NONE" ]; then
                ST_MESSAGE="Test Path đã phục hồi qua LAN"
                ST_EVENT_STATUS="RECOVERED"
            elif [ "$ST_PREV_PATH" = "LAN" ] &&
                 [ "$ST_PREV_IFACE" != "$ST_EVENT_IFACE" ]; then
                ST_MESSAGE="Test Path LAN đổi interface"
            fi
            ;;
        WIFI5G)
            if [ "$ST_PREV_PATH" = "LAN" ]; then
                ST_SEVERITY="WARNING"
                ST_MESSAGE="Test Path chuyển từ LAN sang WiFi"
            elif [ "$ST_PREV_PATH" = "NONE" ]; then
                ST_MESSAGE="Test Path đã phục hồi qua WiFi"
                ST_EVENT_STATUS="RECOVERED"
            elif [ "$ST_PREV_PATH" = "WIFI5G" ] &&
                 [ "$ST_PREV_IFACE" != "$ST_EVENT_IFACE" ]; then
                ST_MESSAGE="Test Path WiFi đổi interface"
            fi
            ;;
    esac

    if [ -n "$ST_MESSAGE" ]; then
        event_add \
    "TEST_PATH" \
    "$ST_SEVERITY" \
    "$ST_EVENT_STATUS" \
    "$ST_MESSAGE" || return 1
    fi

    {
        printf '%s\n' "$ST_EVENT_TS"
        printf '%s\n' "$ST_CURRENT"
    } > "$ST_EVENT_TMP" || return 1

    mv "$ST_EVENT_TMP" "$ST_EVENT_STATE" || return 1

    return 0
}
