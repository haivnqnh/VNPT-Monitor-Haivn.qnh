
#!/bin/sh

# ==================================================
# VNPT Monitor Core v7.0
# Phase 1 - Real Service Quality Engine
#
# RTT uses average value (AVG).
# ICMP unavailable is not treated as packet loss.
# ==================================================

BASE="/overlay/vnpt-monitor"

. "$BASE/config/service-quality.conf"
. "$BASE/lib/uplink.sh"

# --------------------------------------------------
# JSON escape
# --------------------------------------------------

json_escape()
{
    printf '%s' "$1" |
    sed 's/\\/\\\\/g; s/"/\\"/g'
}

# --------------------------------------------------
# URL -> HOST
# --------------------------------------------------

get_host()
{
    printf '%s\n' "$1" |
    sed -n 's#^[a-zA-Z]*://\([^/]*\)/.*#\1#p' |
    cut -d: -f1
}

# --------------------------------------------------
# DNS -> IPv4
# --------------------------------------------------

resolve_ipv4()
{
    HOST="$1"

    nslookup "$HOST" 2>/dev/null |
    sed -n "/^Address: /s/^Address: //p" |
    grep -E "^[0-9]+.[0-9]+.[0-9]+.[0-9]+$" |
    head -1
}

# --------------------------------------------------
# RTT - AVERAGE
# --------------------------------------------------

measure_rtt()
{
    IP="$1"
    IFACE="$2"

    [ -z "$IP" ] && return

    ping \
        -I "$IFACE" \
        -c "$SQ_RTT_COUNT" \
        -W "$SQ_PING_TIMEOUT" \
        "$IP" 2>/dev/null |
    awk -F'/' '
        /rtt|round-trip/ {
            v=$4
            gsub(/ ms/, "", v)
            gsub(/[^0-9.]/, "", v)

            if (v != "") {
                printf "%.3f\n", v
                exit
            }
        }
    '
}

# --------------------------------------------------
# PACKET LOSS
# --------------------------------------------------

measure_loss()
{
    IP="$1"
    IFACE="$2"

    [ -z "$IP" ] && return

    ping \
        -I "$IFACE" \
        -c "$SQ_RTT_COUNT" \
        -W "$SQ_PING_TIMEOUT" \
        "$IP" 2>/dev/null |
    awk '
        /packet loss/ {
            for (i=1; i<=NF; i++) {
                if ($i ~ /%/) {
                    v=$i
                    gsub(/%/, "", v)

                    if (v ~ /^[0-9.]+$/) {
                        printf "%.1f\n", v
                        exit
                    }
                }
            }
        }
    '
}

# --------------------------------------------------
# CURL HTTP
# --------------------------------------------------

measure_http()
{
    NAME="$1"
    URL="$2"
    IFACE="$3"

    curl -4 -sS \
        --interface "$IFACE" \
        --connect-timeout "$SQ_CONNECT_TIMEOUT" \
        --max-time "$SQ_TOTAL_TIMEOUT" \
        -L \
        -o /dev/null \
        -w '%{http_code}|%{time_namelookup}|%{time_connect}|%{time_appconnect}|%{time_starttransfer}|%{time_total}|%{remote_ip}|%{size_download}|%{speed_download}' \
        "$URL" 2>/dev/null
}

# --------------------------------------------------
# SERVICE TEST
# --------------------------------------------------


service_test()
{
    NAME="$1"
    URL="$2"
    GROUP="$3"

    IFACE="$4"
    TEST_MODE="${5:-AUTO}"
    TEST_PATH="${6:-NONE}"
    TEST_FALLBACK="${7:-0}"

    if [ -z "$IFACE" ] || [ "$IFACE" = "NONE" ]; then
        printf '{"service":"%s","group":"%s","selected_mode":"%s","active_path":"%s","active_interface":"NONE","fallback":%s,"uplink":"NONE","status":"NO_UPLINK"}\n' \
            "$(json_escape "$NAME")" \
            "$(json_escape "$GROUP")" \
            "$(json_escape "$TEST_MODE")" \
            "$(json_escape "$TEST_PATH")" \
            "$TEST_FALLBACK"
        return
    fi

    HOST="$(get_host "$URL")"

    # HTTP TRANSACTION
    RESULT="$(measure_http "$NAME" "$URL" "$IFACE")"

    if [ -z "$RESULT" ]; then
        printf '{"service":"%s","group":"%s","uplink":"%s","selected_mode":"%s","active_path":"%s","active_interface":"%s","fallback":%s,"status":"ERROR","host":"%s"}\n' \
            "$(json_escape "$NAME")" \
            "$(json_escape "$GROUP")" \
            "$(json_escape "$IFACE")" \
            "$(json_escape "$TEST_MODE")" \
            "$(json_escape "$TEST_PATH")" \
            "$(json_escape "$IFACE")" \
            "$TEST_FALLBACK" \
            "$(json_escape "$HOST")"
        return
    fi

    HTTP="$(echo "$RESULT" | cut -d'|' -f1)"
    DNS="$(echo "$RESULT" | cut -d'|' -f2)"
    CONNECT="$(echo "$RESULT" | cut -d'|' -f3)"
    TLS="$(echo "$RESULT" | cut -d'|' -f4)"
    TTFB="$(echo "$RESULT" | cut -d'|' -f5)"
    TOTAL="$(echo "$RESULT" | cut -d'|' -f6)"
    REMOTE_IP="$(echo "$RESULT" | cut -d'|' -f7)"
    SIZE="$(echo "$RESULT" | cut -d'|' -f8)"
    SPEED="$(echo "$RESULT" | cut -d'|' -f9)"

    [ -z "$REMOTE_IP" ] && REMOTE_IP="$(resolve_ipv4 "$HOST")"

    # RTT / LOSS / ICMP STATUS
    RTT="$(measure_rtt "$REMOTE_IP" "$IFACE")"
    LOSS="$(measure_loss "$REMOTE_IP" "$IFACE")"

    if [ -n "$RTT" ] && [ -n "$LOSS" ]; then
        ICMP_STATUS="OK"
    else
        ICMP_STATUS="UNAVAILABLE"
        RTT=""
        LOSS=""
    fi

    # SPEED Mbps
    SPEED_MBPS="0"

    if [ -n "$SPEED" ]; then
        SPEED_MBPS="$(awk "BEGIN {printf \"%.3f\", ($SPEED * 8) / 1000000}")"
    fi

    # QUALITY SCORE
    SCORE=100

    # RTT: score only when ICMP is available
    if [ "$ICMP_STATUS" = "OK" ]; then
        if awk "BEGIN {exit !($RTT >= 250)}"; then
            SCORE=$((SCORE-25))
        elif awk "BEGIN {exit !($RTT >= 150)}"; then
            SCORE=$((SCORE-15))
        elif awk "BEGIN {exit !($RTT >= 80)}"; then
            SCORE=$((SCORE-8))
        fi

        # PACKET LOSS
        if awk "BEGIN {exit !($LOSS >= 5)}"; then
            SCORE=$((SCORE-35))
        elif awk "BEGIN {exit !($LOSS >= 2)}"; then
            SCORE=$((SCORE-20))
        elif awk "BEGIN {exit !($LOSS > 0)}"; then
            SCORE=$((SCORE-8))
        fi
    fi

    # TTFB
    if awk "BEGIN {exit !($TTFB >= 3)}"; then
        SCORE=$((SCORE-25))
    elif awk "BEGIN {exit !($TTFB >= 1.5)}"; then
        SCORE=$((SCORE-15))
    elif awk "BEGIN {exit !($TTFB >= 0.8)}"; then
        SCORE=$((SCORE-8))
    fi

    # TOTAL
    if awk "BEGIN {exit !($TOTAL >= 8)}"; then
        SCORE=$((SCORE-15))
    elif awk "BEGIN {exit !($TOTAL >= 4)}"; then
        SCORE=$((SCORE-8))
    fi

    [ "$SCORE" -lt 0 ] && SCORE=0

    # LEVEL
    if [ "$HTTP" = "0" ]; then
        LEVEL="MAT_KET_NOI"

    elif [ "$ICMP_STATUS" = "OK" ] &&
         awk "BEGIN {exit !($LOSS >= 5)}"; then
        LEVEL="RAT_KEM"

    elif [ "$SCORE" -lt 40 ]; then
        LEVEL="RAT_KEM"

    elif [ "$SCORE" -lt 60 ]; then
        LEVEL="KEM"

    elif [ "$SCORE" -lt 75 ]; then
        LEVEL="CHAM"

    elif [ "$SCORE" -lt 90 ]; then
        LEVEL="KHA"

    else
        LEVEL="TOT"
    fi

    # OUTPUT
    if [ "$ICMP_STATUS" = "OK" ]; then
        RTT_JSON="$RTT"
        LOSS_JSON="$LOSS"
    else
        RTT_JSON="null"
        LOSS_JSON="null"
    fi

    printf '{"service":"%s","group":"%s","uplink":"%s","selected_mode":"%s","active_path":"%s","active_interface":"%s","fallback":%s,"status":"OK","icmp_status":"%s","host":"%s","http":%s,"remote_ip":"%s","dns":%.3f,"connect":%.3f,"tls":%.3f,"ttfb":%.3f,"total":%.3f,"rtt":%s,"loss":%s,"size":%s,"speed":%s,"speed_mbps":%.3f,"score":%s,"level":"%s"}\n' \
        "$(json_escape "$NAME")" \
        "$(json_escape "$GROUP")" \
        "$(json_escape "$IFACE")" \
        "$(json_escape "$TEST_MODE")" \
        "$(json_escape "$TEST_PATH")" \
        "$(json_escape "$IFACE")" \
        "$TEST_FALLBACK" \
        "$ICMP_STATUS" \
        "$(json_escape "$HOST")" \
        "${HTTP:-0}" \
        "$(json_escape "$REMOTE_IP")" \
        "${DNS:-0}" \
        "${CONNECT:-0}" \
        "${TLS:-0}" \
        "${TTFB:-0}" \
        "${TOTAL:-0}" \
        "$RTT_JSON" \
        "$LOSS_JSON" \
        "${SIZE:-0}" \
        "${SPEED:-0}" \
        "${SPEED_MBPS:-0}" \
        "${SCORE:-0}" \
        "$LEVEL"
}

