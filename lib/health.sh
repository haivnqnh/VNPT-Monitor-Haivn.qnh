
#!/bin/sh
#
# VNPT Monitor Core
# health.sh
#

########################################################
# LOAD
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# RESULT VARIABLES
########################################################

HEALTH_STATUS="UNKNOWN"
HEALTH_MESSAGE="Chua dánh giá s?c kh?e h? th?ng"

########################################################
# MAIN COLLECT
########################################################

health_collect() {

    HEALTH_STATUS="OK"
    HEALTH_MESSAGE="T?t c? thành ph?n giám sát ho?t d?ng bình thu?ng"

    # Health is an aggregator only; it evaluates existing module results.
    if [ -z "${INET_STATUS+x}" ] || [ -z "$INET_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái Internet"
        return
    fi

    if [ -z "${PING_STATUS+x}" ] || [ -z "$PING_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái Ping"
        return
    fi

    if [ -z "${GW_STATUS+x}" ] || [ -z "$GW_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái Gateway"
        return
    fi

    if [ -z "${DNS_STATUS+x}" ] || [ -z "$DNS_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái DNS"
        return
    fi

    if [ -z "${HTTP_STATUS+x}" ] || [ -z "$HTTP_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái HTTP"
        return
    fi

    if [ -z "${WIFI_STATUS+x}" ] || [ -z "$WIFI_STATUS" ]; then
        HEALTH_STATUS="UNKNOWN"
        HEALTH_MESSAGE="Thi?u tr?ng thái WiFi"
        return
    fi

    if [ "$INET_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="K?t n?i Internet l?i"
        return
    fi

    if [ "$PING_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="Ki?m tra Ping l?i"
        return
    fi

    if [ "$GW_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="Ki?m tra Gateway l?i"
        return
    fi

    if [ "$DNS_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="Ki?m tra DNS l?i"
        return
    fi

    if [ "$HTTP_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="Ki?m tra HTTP l?i"
        return
    fi

    if [ "$WIFI_STATUS" = "FAIL" ]; then
        HEALTH_STATUS="FAIL"
        HEALTH_MESSAGE="Ki?m tra WiFi l?i"
        return
    fi

}

########################################################
# JSON
########################################################

health_json() {

cat <<EOF
"health":{
"status":"$(safe_string "$HEALTH_STATUS")",
"message":"$(safe_string "$HEALTH_MESSAGE")"
}
EOF

}

########################################################
# SELF TEST
########################################################

health_test() {

    health_collect
    health_json

}

########################################################
# END
########################################################
