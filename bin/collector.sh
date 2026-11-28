#!/bin/sh

#
# VNPT Monitor Core v5.2
# collector.sh
#

########################################################
# PATH
########################################################

BASE="/overlay/vnpt-monitor"

LIB="$BASE/lib"
CACHE="$BASE/cache"
TMP="$BASE/tmp"

TMP_JSON="$TMP/dashboard.json.tmp"
DASHBOARD_JSON="$CACHE/dashboard.json"

########################################################
# LOAD
########################################################

. "$LIB/common.sh"
. "$LIB/internet.sh"
. "$LIB/wifi.sh"
. "$LIB/system.sh"
. "$LIB/history.sh"
. "$LIB/events.sh"
. "$LIB/alert.sh"
. "$LIB/performance.sh"
. "$LIB/uplink.sh"

########################################################
# HEADER
########################################################

json_begin() {

cat <<EOF
{
"timestamp":"$(timestamp)",
"epoch":$(epoch),
EOF

}

########################################################
# INTERNET
########################################################

json_internet() {

    internet_collect

    internet_json

}

########################################################
# WIFI
########################################################

json_wifi() {

    wifi_json

}

########################################################
# SYSTEM
########################################################

json_system() {

    system_collect

    system_json

}

########################################################
# UPLINK
########################################################

json_uplink() {

    uplink_collect

    cat <<EOF
"uplink":{
"gateway":"$(safe_string "$UPLINK_GATEWAY")",
"lan":{
"interface":"$(safe_string "$UPLINK_LAN_IF")",
"status":"$(safe_string "$UPLINK_LAN_STATUS")",
"fail":$(safe_number "$(uplink_read_fail lan)")
},
"wifi":{
"interface":"$(safe_string "$UPLINK_WIFI_IF")",
"status":"$(safe_string "$UPLINK_WIFI_STATUS")",
"fail":$(safe_number "$(uplink_read_fail wifi)")
}
}
EOF

}

########################################################
# PERFORMANCE
########################################################

json_performance() {

    performance_collect

    performance_json

}

########################################################
# FOOTER
########################################################

json_end() {

cat <<EOF
}
EOF

}

########################################################
# EVENTS
########################################################

process_events() {

    event_state_check \
        "INTERNET" \
        "$INET_STATUS" \
        "Kết nối Internet bị gián đoạn" || return 1

    alert_process \
        "INTERNET" \
        "$INET_STATUS" \
        "ERROR" \
        "Kết nối Internet bị gián đoạn" || return 1

    event_state_check \
        "PING" \
        "$PING_STATUS" \
        "Ping $PING_TARGET thất bại" || return 1

    alert_process \
        "PING" \
        "$PING_STATUS" \
        "ERROR" \
        "Ping $PING_TARGET thất bại" || return 1

    event_state_check \
    "GATEWAY" \
    "$GW_STATUS" \
    "Gateway $UPLINK_GATEWAY không phản hồi" || return 1

    alert_process \
    "GATEWAY" \
    "$GW_STATUS" \
    "ERROR" \
    "Gateway $UPLINK_GATEWAY không phản hồi" || return 1

    event_state_check \
        "DNS" \
        "$DNS_STATUS" \
        "Kiểm tra DNS thất bại" || return 1

    alert_process \
        "DNS" \
        "$DNS_STATUS" \
        "ERROR" \
        "Kiểm tra DNS thất bại" || return 1

        event_state_check \
        "WIFI" \
        "$(wifi_status)" \
        "Kết nối WiFi bị gián đoạn" || return 1

    alert_process \
        "WIFI" \
        "$(wifi_status)" \
        "ERROR" \
        "Kết nối WiFi bị gián đoạn" || return 1

}

########################################################
# BUILD
########################################################

build_dashboard() {

{
    json_begin

    json_internet

    echo ","

    json_wifi

    echo ","

    json_system

    echo ","

    json_uplink

    echo ","

    json_performance

    echo

    json_end

} > "$TMP_JSON"

}

########################################################
# VALIDATE
########################################################

validate_dashboard() {

    if command -v jsonfilter >/dev/null 2>&1
    then
        jsonfilter -i "$TMP_JSON" -e '@' >/dev/null 2>&1
        return $?
    fi

    return 0

}

########################################################
# SAVE
########################################################

save_dashboard() {

    mkdir -p "$CACHE"
    mkdir -p "$TMP"

    mv "$TMP_JSON" "$DASHBOARD_JSON"

}

########################################################
# CLEAN
########################################################

cleanup() {

    rm -f "$TMP_JSON"

}

########################################################
# MAIN
########################################################

main() {

    mkdir -p "$CACHE"
    mkdir -p "$TMP"

    build_dashboard

    if validate_dashboard
    then

        save_dashboard

        process_events || log_warn "collector: event processing failed"

        history_init
        history_append
        history_rotate

        service_test_history_append || log_warn "collector: service test history append failed"
        service_test_history_rotate || log_warn "collector: service test history rotate failed"
        service_test_path_event_check || log_warn "collector: service test path event processing failed"

    else

        log_error "collector: invalid dashboard.json"

        cleanup

        exit 1

    fi

}

########################################################
# ENTRY
########################################################

main

exit 0