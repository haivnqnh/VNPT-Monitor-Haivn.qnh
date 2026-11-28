#!/bin/sh
#
# VNPT Monitor Core
# performance.sh v1.1
#

########################################################
# LOAD
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# RESULT VARIABLES
########################################################

PERF_STATUS="UNKNOWN"

PERF_PING_LATENCY=0
PERF_PING_JITTER=0
PERF_PING_LOSS=0

PERF_GW_LATENCY=0
PERF_GW_JITTER=0
PERF_GW_LOSS=0

PERF_WIFI_TX=0
PERF_WIFI_RX=0
PERF_WIFI_NOISE=0

PERF_PING_LEVEL="UNKNOWN"
PERF_GW_LEVEL="UNKNOWN"
PERF_WIFI_LEVEL="UNKNOWN"

########################################################
# LATENCY LEVEL
########################################################

performance_latency_level() {

    value="$1"

    if ! is_number "$value"; then
        echo UNKNOWN
        return
    fi

    if [ "$value" -ge "$LATENCY_CRITICAL" ]; then
        echo CRITICAL
    elif [ "$value" -ge "$LATENCY_WARNING" ]; then
        echo WARNING
    else
        echo EXCELLENT
    fi
}

########################################################
# LOSS LEVEL
########################################################

performance_loss_level() {

    value="$1"

    if ! is_number "$value"; then
        echo UNKNOWN
        return
    fi

    if [ "$value" -ge "$LOSS_CRITICAL" ]; then
        echo CRITICAL
    elif [ "$value" -ge "$LOSS_WARNING" ]; then
        echo WARNING
    else
        echo EXCELLENT
    fi
}

########################################################
# WIFI RATE LEVEL
########################################################

performance_wifi_rate_level() {

    value="$1"
    warning="$2"
    critical="$3"

    if ! is_number "$value"; then
        echo UNKNOWN
        return
    fi

    awk -v value="$value" \
        -v warning="$warning" \
        -v critical="$critical" '
        BEGIN {
            if (value < critical)
                print "CRITICAL"
            else if (value < warning)
                print "WARNING"
            else
                print "EXCELLENT"
        }
        '
}

########################################################
# WORST LEVEL
########################################################

performance_worst() {

    result="EXCELLENT"

    for level in "$@"
    do
        case "$level" in
            CRITICAL)
                echo CRITICAL
                return
            ;;
            WARNING)
                result="WARNING"
            ;;
            UNKNOWN)
                [ "$result" = "EXCELLENT" ] && result="UNKNOWN"
            ;;
        esac
    done

    echo "$result"
}

########################################################
# COLLECT
########################################################

performance_collect() {

    PERF_STATUS="UNKNOWN"

    PERF_PING_LATENCY="${PING_LATENCY:-0}"
    PERF_PING_JITTER="${PING_JITTER:-0}"
    PERF_PING_LOSS="${PING_LOSS:-0}"

    PERF_GW_LATENCY="${GW_LATENCY:-0}"
    PERF_GW_JITTER="${GW_JITTER:-0}"
    PERF_GW_LOSS="${GW_LOSS:-0}"

    if command -v wifi_tx_rate >/dev/null 2>&1
then
    PERF_WIFI_TX="$(wifi_tx_rate)"
else
    PERF_WIFI_TX="${TX_RATE:-0}"
fi

if command -v wifi_rx_rate >/dev/null 2>&1
then
    PERF_WIFI_RX="$(wifi_rx_rate)"
else
    PERF_WIFI_RX="${RX_RATE:-0}"
fi

if command -v wifi_noise >/dev/null 2>&1
then
    PERF_WIFI_NOISE="$(wifi_noise)"
else
    PERF_WIFI_NOISE="${NOISE:-0}"
fi

    ping_latency_level="$(performance_latency_level "$PERF_PING_LATENCY")"
    ping_loss_level="$(performance_loss_level "$PERF_PING_LOSS")"

    gw_latency_level="$(performance_latency_level "$PERF_GW_LATENCY")"
    gw_loss_level="$(performance_loss_level "$PERF_GW_LOSS")"

    wifi_tx_level="$(performance_wifi_rate_level \
        "$PERF_WIFI_TX" \
        "$WIFI_TX_WARNING" \
        "$WIFI_TX_CRITICAL")"

    wifi_rx_level="$(performance_wifi_rate_level \
        "$PERF_WIFI_RX" \
        "$WIFI_RX_WARNING" \
        "$WIFI_RX_CRITICAL")"

    PERF_PING_LEVEL="$(performance_worst \
        "$ping_latency_level" \
        "$ping_loss_level")"

    PERF_GW_LEVEL="$(performance_worst \
        "$gw_latency_level" \
        "$gw_loss_level")"

    PERF_WIFI_LEVEL="$(performance_worst \
        "$wifi_tx_level" \
        "$wifi_rx_level")"

    PERF_STATUS="$(performance_worst \
        "$PERF_PING_LEVEL" \
        "$PERF_GW_LEVEL" \
        "$PERF_WIFI_LEVEL")"

    if [ "${PING_STATUS:-OK}" = "FAIL" ] ||
       [ "${GW_STATUS:-OK}" = "FAIL" ] ||
       [ "${WIFI_STATUS:-OK}" = "FAIL" ]
    then
        if [ "$PERF_STATUS" = "EXCELLENT" ]; then
            PERF_STATUS="DEGRADED"
        fi
    fi
}

########################################################
# JSON
########################################################

performance_json() {

cat <<EOF
"performance":{
    "status":"$(safe_string "$PERF_STATUS")",
    "ping":{
        "level":"$(safe_string "$PERF_PING_LEVEL")",
        "latency":$(safe_number "$PERF_PING_LATENCY"),
        "jitter":$(safe_number "$PERF_PING_JITTER"),
        "loss":$(safe_number "$PERF_PING_LOSS")
    },
    "gateway":{
        "level":"$(safe_string "$PERF_GW_LEVEL")",
        "latency":$(safe_number "$PERF_GW_LATENCY"),
        "jitter":$(safe_number "$PERF_GW_JITTER"),
        "loss":$(safe_number "$PERF_GW_LOSS")
    },
    "wifi":{
        "level":"$(safe_string "$PERF_WIFI_LEVEL")",
        "tx_rate":$(safe_number "$PERF_WIFI_TX"),
        "rx_rate":$(safe_number "$PERF_WIFI_RX"),
        "noise":$(safe_number "$PERF_WIFI_NOISE")
    }
}
EOF

}

########################################################
# SELF TEST
########################################################

performance_test() {

    PING_STATUS="OK"
    GW_STATUS="OK"
    WIFI_STATUS="OK"

    PING_LATENCY="20"
    PING_JITTER="3"
    PING_LOSS="0"

    GW_LATENCY="1"
    GW_JITTER="1"
    GW_LOSS="0"

    TX_RATE="500"
    RX_RATE="800"
    NOISE="-95"

    performance_collect
    performance_json
}

########################################################
# END
########################################################
