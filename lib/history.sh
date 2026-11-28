#!/bin/sh

########################################################
# VNPT Monitor Core
# History Module v2
########################################################

HISTORY_DIR="${BASE}/history"
HISTORY_FILE="${HISTORY_DIR}/dashboard.csv"

MAX_HISTORY_LINES=3000
SERVICE_TEST_HISTORY_FILE="${HISTORY_DIR}/service-test.csv"
SERVICE_TEST_MAX_LINES=501
SERVICE_TEST_STATE_FILE="${CACHE}/service-test-history.state"

SERVICE_TEST_HISTORY_HEADER="timestamp,epoch,selected_mode,active_path,active_interface,status,fallback"

HISTORY_HEADER="timestamp,epoch,internet,wifi,latency,jitter,loss,gateway,tx_rate,rx_rate,mem_usage,cpu_load1,cloudflare_code,cloudflare_latency,google_code,google_latency,facebook_code,facebook_latency,tiktok_code,tiktok_latency"

########################################################
# INIT
########################################################

history_init() {

    mkdir -p "$HISTORY_DIR"

    if [ ! -f "$HISTORY_FILE" ]
    then
        echo "$HISTORY_HEADER" > "$HISTORY_FILE"
        return 0
    fi

    ####################################################
    # MIGRATE OLD HISTORY
    ####################################################

    OLD_HEADER=$(head -n 1 "$HISTORY_FILE" 2>/dev/null)

    if [ "$OLD_HEADER" != "$HISTORY_HEADER" ]
    then

        case "$OLD_HEADER" in

            "timestamp,epoch,internet,wifi,latency,jitter,loss,gateway,tx_rate,rx_rate,mem_usage,cpu_load1")

                {
                    echo "$HISTORY_HEADER"

                    tail -n +2 "$HISTORY_FILE" | while IFS= read -r LINE
                    do
                        [ -n "$LINE" ] || continue

                        echo "${LINE},,,,,,,,"
                    done

                } > "${HISTORY_FILE}.tmp"

                mv "${HISTORY_FILE}.tmp" "$HISTORY_FILE"

            ;;

            *)
                # Unknown format:
                # do not destroy existing history
                return 0
            ;;

        esac
    fi
}

########################################################
# JSON READ
########################################################

history_json_get() {

    local path="$1"

    jsonfilter \
        -i "$CACHE/dashboard.json" \
        -e "$path" \
        2>/dev/null
}

########################################################
# APPEND
########################################################

history_append() {

    [ -f "$CACHE/dashboard.json" ] || return

    local TS
    local EP

    local INTERNET
    local WIFI

    local LATENCY
    local JITTER
    local LOSS
    local GW

    local TX
    local RX

    local MEM
    local CPU

    local CLOUDFLARE_CODE
    local CLOUDFLARE_LATENCY

    local GOOGLE_CODE
    local GOOGLE_LATENCY

    local FACEBOOK_CODE
    local FACEBOOK_LATENCY

    local TIKTOK_CODE
    local TIKTOK_LATENCY

    ####################################################
    # BASIC
    ####################################################

    TS=$(date '+%Y-%m-%d %H:%M:%S')
    EP=$(date +%s)

    INTERNET=$(history_json_get '@.internet.status')
    WIFI=$(history_json_get '@.wifi.status')

    LATENCY=$(history_json_get '@.internet.ping.latency')
    JITTER=$(history_json_get '@.internet.ping.jitter')
    LOSS=$(history_json_get '@.internet.ping.loss')

    GW=$(history_json_get '@.internet.gateway.latency')

    TX=$(history_json_get '@.wifi.tx_rate')
    RX=$(history_json_get '@.wifi.rx_rate')

    MEM=$(history_json_get '@.system.memory.usage')
    CPU=$(history_json_get '@.system.cpu.load1')

    ####################################################
    # CLOUDFLARE
    ####################################################

    CLOUDFLARE_CODE=$(history_json_get '@.internet.cloudflare.code')
    CLOUDFLARE_LATENCY=$(history_json_get '@.internet.cloudflare.latency')

    ####################################################
    # GOOGLE
    ####################################################

    GOOGLE_CODE=$(history_json_get '@.internet.google.code')
    GOOGLE_LATENCY=$(history_json_get '@.internet.google.latency')

    ####################################################
    # FACEBOOK
    ####################################################

    FACEBOOK_CODE=$(history_json_get '@.internet.facebook.code')
    FACEBOOK_LATENCY=$(history_json_get '@.internet.facebook.latency')

    ####################################################
    # TIKTOK
    ####################################################

    TIKTOK_CODE=$(history_json_get '@.internet.tiktok.code')
    TIKTOK_LATENCY=$(history_json_get '@.internet.tiktok.latency')

    ####################################################
    # WRITE
    ####################################################

    echo "${TS},${EP},${INTERNET},${WIFI},${LATENCY},${JITTER},${LOSS},${GW},${TX},${RX},${MEM},${CPU},${CLOUDFLARE_CODE},${CLOUDFLARE_LATENCY},${GOOGLE_CODE},${GOOGLE_LATENCY},${FACEBOOK_CODE},${FACEBOOK_LATENCY},${TIKTOK_CODE},${TIKTOK_LATENCY}" \
        >> "$HISTORY_FILE"
}

########################################################
# ROTATE
########################################################

history_rotate() {

    [ -f "$HISTORY_FILE" ] || return

    local LINES

    LINES=$(wc -l < "$HISTORY_FILE")

    [ -n "$LINES" ] || return

    if [ "$LINES" -gt "$MAX_HISTORY_LINES" ]
    then

        {
            echo "$HISTORY_HEADER"

            tail -n $((MAX_HISTORY_LINES-1)) "$HISTORY_FILE"

        } > "${HISTORY_FILE}.tmp"

        mv "${HISTORY_FILE}.tmp" "$HISTORY_FILE"
    fi
}

########################################################
# COUNT
########################################################

history_count() {

    [ -f "$HISTORY_FILE" ] || {
        echo 0
        return
    }

    local COUNT

    COUNT=$(wc -l < "$HISTORY_FILE")

    [ "$COUNT" -gt 0 ] && COUNT=$((COUNT-1))

    echo "$COUNT"
}

########################################################
# LAST RECORD
########################################################

history_last() {

    [ -f "$HISTORY_FILE" ] || return

    tail -n 1 "$HISTORY_FILE"
}

########################################################
# CLEAR
########################################################

history_clear() {

    rm -f "$HISTORY_FILE"

    history_init
}

########################################################
# EXPORT
########################################################

history_export() {

    echo "$HISTORY_FILE"
}

########################################################
# SELF TEST
########################################################

history_test() {

    history_init

    echo
    echo "===== HISTORY ====="

    echo "File    : $HISTORY_FILE"
    echo "Records : $(history_count)"

    echo
    echo "Header:"

    head -n 1 "$HISTORY_FILE"

    echo
    echo "Last Record:"

    history_last

    echo
    echo "Export File:"

    history_export
}

########################################################
# SERVICE TEST HISTORY - B1.3.2
########################################################

service_test_history_init() {

    mkdir -p "$HISTORY_DIR" || return 1
    mkdir -p "$CACHE" || return 1

    if [ ! -f "$SERVICE_TEST_HISTORY_FILE" ]; then
        printf '%s\n' "$SERVICE_TEST_HISTORY_HEADER" \
            > "$SERVICE_TEST_HISTORY_FILE" || return 1
    fi

    return 0
}

service_test_history_append() {

    SERVICE_JSON="$CACHE/service-quality.json"

    [ -f "$SERVICE_JSON" ] || return 0
    command -v jsonfilter >/dev/null 2>&1 || return 1

    service_test_history_init || return 1

    ST_TS=$(jsonfilter -i "$SERVICE_JSON" -e '@.timestamp' 2>/dev/null)
    ST_MODE=$(jsonfilter -i "$SERVICE_JSON" -e '@.test_path.selected_mode' 2>/dev/null)
    ST_PATH=$(jsonfilter -i "$SERVICE_JSON" -e '@.test_path.active_path' 2>/dev/null)
    ST_IFACE=$(jsonfilter -i "$SERVICE_JSON" -e '@.test_path.active_interface' 2>/dev/null)
    ST_STATUS=$(jsonfilter -i "$SERVICE_JSON" -e '@.test_path.status' 2>/dev/null)
    ST_FALLBACK=$(jsonfilter -i "$SERVICE_JSON" -e '@.test_path.fallback' 2>/dev/null)

    [ -n "$ST_TS" ] || return 1
    [ -n "$ST_MODE" ] || return 1
    [ -n "$ST_PATH" ] || return 1
    [ -n "$ST_IFACE" ] || return 1

    case "$ST_STATUS" in
        UP|DOWN|CONFIG_ERROR) ;;
        *) return 1 ;;
    esac

    case "$ST_FALLBACK" in
        0|1) ;;
        *) return 1 ;;
    esac

    case "$ST_TS" in
        ????-??-??\ ??:??:??) ;;
        *) return 1 ;;
    esac

    ST_EPOCH=$(date -d "$ST_TS" +%s 2>/dev/null)
    case "$ST_EPOCH" in
        ''|*[!0-9]*) return 1 ;;
    esac

    ST_LAST=""
    [ -f "$SERVICE_TEST_STATE_FILE" ] &&
        ST_LAST=$(cat "$SERVICE_TEST_STATE_FILE" 2>/dev/null)

    # Do not append the same result twice.
    [ "$ST_TS" = "$ST_LAST" ] && return 0

    printf '%s,%s,%s,%s,%s,%s,%s\n' \
        "$ST_TS" \
        "$ST_EPOCH" \
        "$ST_MODE" \
        "$ST_PATH" \
        "$ST_IFACE" \
        "$ST_STATUS" \
        "$ST_FALLBACK" \
        >> "$SERVICE_TEST_HISTORY_FILE" || return 1

    # Save processed timestamp only after successful append.
    printf '%s\n' "$ST_TS" > "${SERVICE_TEST_STATE_FILE}.tmp" || return 1
    mv "${SERVICE_TEST_STATE_FILE}.tmp" "$SERVICE_TEST_STATE_FILE" || return 1

    return 0
}

service_test_history_rotate() {

    [ -f "$SERVICE_TEST_HISTORY_FILE" ] || return 0

    ST_LINES=$(wc -l < "$SERVICE_TEST_HISTORY_FILE")
    [ -n "$ST_LINES" ] || return 0

    if [ "$ST_LINES" -gt "$SERVICE_TEST_MAX_LINES" ]; then
        {
            printf '%s\n' "$SERVICE_TEST_HISTORY_HEADER"
            tail -n 500 "$SERVICE_TEST_HISTORY_FILE"
        } > "${SERVICE_TEST_HISTORY_FILE}.tmp" || return 1

        mv "${SERVICE_TEST_HISTORY_FILE}.tmp" \
            "$SERVICE_TEST_HISTORY_FILE" || return 1
    fi

    return 0
}
