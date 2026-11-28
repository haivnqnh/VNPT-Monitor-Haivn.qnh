#!/bin/sh

########################################################
# VNPT Monitor Core
# Full Telegram Report
########################################################

BASE="/overlay/vnpt-monitor"

CONFIG="$BASE/config"
HISTORY_FILE="$BASE/history/dashboard.csv"
EVENT_FILE="$BASE/history/events.log"

[ -f "$CONFIG/monitor.conf" ] && . "$CONFIG/monitor.conf"

. "$BASE/lib/common.sh"
. "$BASE/lib/telegram.sh"

REPORT_TITLE="🤖 VNPT MONITOR Haivn.QNH"

########################################################
# VALIDATE TIME
########################################################

valid_time() {

    echo "$1" | grep -Eq '^[0-9][0-9]:[0-9][0-9]$' || return 1

    HH="${1%:*}"
    MM="${1#*:}"

    HH="${HH#0}"
    MM="${MM#0}"

    [ -n "$HH" ] || HH=0
    [ -n "$MM" ] || MM=0

    [ "$HH" -ge 0 ] 2>/dev/null || return 1
    [ "$HH" -le 23 ] 2>/dev/null || return 1
    [ "$MM" -ge 0 ] 2>/dev/null || return 1
    [ "$MM" -le 59 ] 2>/dev/null || return 1

    return 0
}

########################################################
# TIME TO SECOND
########################################################

time_to_sec() {

    local VALUE="$1"
    local HH="${VALUE%:*}"
    local MM="${VALUE#*:}"

    HH="${HH#0}"
    MM="${MM#0}"

    [ -n "$HH" ] || HH=0
    [ -n "$MM" ] || MM=0

    echo $((HH * 3600 + MM * 60))
}

########################################################
# GENERATE STATISTICS
########################################################

report_stats() {

    local START_SEC="$1"
    local END_SEC="$2"
    local TODAY="$3"

    [ -f "$HISTORY_FILE" ] || return 1

    awk -F',' \
        -v start="$START_SEC" \
        -v end="$END_SEC" \
        -v today="$TODAY" '

BEGIN {

    total=0

    internet_ok=0
    wifi_ok=0

    ping_sum=0
    ping_count=0
    ping_max=0

    gw_sum=0
    gw_count=0
    gw_max=0

    cf_sum=0
    cf_count=0
    cf_max=0
    cf_ok=0

    google_sum=0
    google_count=0
    google_max=0
    google_ok=0

    fb_sum=0
    fb_count=0
    fb_max=0
    fb_ok=0

    tt_sum=0
    tt_count=0
    tt_max=0
    tt_ok=0

    mem_sum=0
    mem_count=0
    mem_max=0

    cpu_sum=0
    cpu_count=0
    cpu_max=0
}

NR == 1 {
    next
}

{
    split($1,d," ")
    split(d[2],t,":")

    sec=(t[1]*3600)+(t[2]*60)+t[3]

    if (d[1] != today)
        next

    if (sec < start || sec > end)
        next

    total++

    if ($3 == "OK")
        internet_ok++

    if ($4 == "OK")
        wifi_ok++

    # Ping
    if ($5 != "") {
        ping_sum += $5
        ping_count++

        if ($5 > ping_max)
            ping_max=$5
    }

    # Gateway
    if ($8 != "") {
        gw_sum += $8
        gw_count++

        if ($8 > gw_max)
            gw_max=$8
    }

    # Cloudflare
    if ($14 != "") {
        cf_sum += $14
        cf_count++

        if ($14 > cf_max)
            cf_max=$14
    }

    if ($13 == "200")
        cf_ok++

    # Google
    if ($16 != "") {
        google_sum += $16
        google_count++

        if ($16 > google_max)
            google_max=$16
    }

    if ($15 == "200")
        google_ok++

    # Facebook
    if ($18 != "") {
        fb_sum += $18
        fb_count++

        if ($18 > fb_max)
            fb_max=$18
    }

    if ($17 == "200")
        fb_ok++

    # TikTok
    if ($20 != "") {
        tt_sum += $20
        tt_count++

        if ($20 > tt_max)
            tt_max=$20
    }

    if ($19 == "200")
        tt_ok++

    # Memory
    if ($11 != "") {
        mem_sum += $11
        mem_count++

        if ($11 > mem_max)
            mem_max=$11
    }

    # CPU
    if ($12 != "") {
        cpu_sum += $12
        cpu_count++

        if ($12 > cpu_max)
            cpu_max=$12
    }
}

END {

    if (total == 0) {
        print "NO_DATA"
        exit
    }

    if (ping_count > 0)
        ping_avg=ping_sum/ping_count
    else
        ping_avg=0

    if (gw_count > 0)
        gw_avg=gw_sum/gw_count
    else
        gw_avg=0

    if (cf_count > 0)
        cf_avg=cf_sum/cf_count
    else
        cf_avg=0

    if (google_count > 0)
        google_avg=google_sum/google_count
    else
        google_avg=0

    if (fb_count > 0)
        fb_avg=fb_sum/fb_count
    else
        fb_avg=0

    if (tt_count > 0)
        tt_avg=tt_sum/tt_count
    else
        tt_avg=0

    if (mem_count > 0)
        mem_avg=mem_sum/mem_count
    else
        mem_avg=0

    if (cpu_count > 0)
        cpu_avg=cpu_sum/cpu_count
    else
        cpu_avg=0

    internet_pct=(internet_ok/total)*100
    wifi_pct=(wifi_ok/total)*100

    cf_pct=(cf_ok/total)*100
    google_pct=(google_ok/total)*100
    fb_pct=(fb_ok/total)*100
    tt_pct=(tt_ok/total)*100

    print "TOTAL=" total

    printf "INTERNET_PCT=%.1f\n",internet_pct
    printf "WIFI_PCT=%.1f\n",wifi_pct

    printf "PING_AVG=%.1f\n",ping_avg
    printf "PING_MAX=%.1f\n",ping_max

    printf "GW_AVG=%.1f\n",gw_avg
    printf "GW_MAX=%.1f\n",gw_max

    printf "CF_AVG=%.1f\n",cf_avg
    printf "CF_MAX=%.1f\n",cf_max
    printf "CF_OK=%.1f\n",cf_pct

    printf "GOOGLE_AVG=%.1f\n",google_avg
    printf "GOOGLE_MAX=%.1f\n",google_max
    printf "GOOGLE_OK=%.1f\n",google_pct

    printf "FB_AVG=%.1f\n",fb_avg
    printf "FB_MAX=%.1f\n",fb_max
    printf "FB_OK=%.1f\n",fb_pct

    printf "TT_AVG=%.1f\n",tt_avg
    printf "TT_MAX=%.1f\n",tt_max
    printf "TT_OK=%.1f\n",tt_pct

    printf "MEM_AVG=%.1f\n",mem_avg
    printf "MEM_MAX=%.1f\n",mem_max

    printf "CPU_AVG=%.2f\n",cpu_avg
    printf "CPU_MAX=%.2f\n",cpu_max
}
' "$HISTORY_FILE"
}

########################################################
# EVENT STATISTICS
########################################################

report_events() {

    local START_SEC="$1"
    local END_SEC="$2"
    local TODAY="$3"

    WAN_DOWN=0
    WIFI_DOWN=0
    INTERNET_DOWN=0
    PING_DOWN=0
    GATEWAY_DOWN=0
    HTTP_DOWN=0
    DNS_DOWN=0

    [ -f "$EVENT_FILE" ] || return 0

    while IFS= read -r LINE
    do

        echo "$LINE" | grep -q "\"timestamp\":\"$TODAY " || continue

        TS="$(echo "$LINE" | sed -n 's/.*"timestamp":"\([^"]*\)".*/\1/p')"
        TYPE="$(echo "$LINE" | sed -n 's/.*"type":"\([^"]*\)".*/\1/p')"
        STATUS="$(echo "$LINE" | sed -n 's/.*"status":"\([^"]*\)".*/\1/p')"

        [ "$STATUS" = "ACTIVE" ] || continue

        TIME="${TS#* }"

        SEC="$(time_to_sec "${TIME%:*}:${TIME#*:}")"

        if [ "$SEC" -lt "$START_SEC" ] || [ "$SEC" -gt "$END_SEC" ]
        then
            continue
        fi

        case "$TYPE" in

            INTERNET)
                INTERNET_DOWN=$((INTERNET_DOWN + 1))
                WAN_DOWN=$((WAN_DOWN + 1))
            ;;

            WIFI)
                WIFI_DOWN=$((WIFI_DOWN + 1))
            ;;

            PING)
                PING_DOWN=$((PING_DOWN + 1))
            ;;

            GATEWAY)
                GATEWAY_DOWN=$((GATEWAY_DOWN + 1))
            ;;

            HTTP)
                HTTP_DOWN=$((HTTP_DOWN + 1))
            ;;

            DNS)
                DNS_DOWN=$((DNS_DOWN + 1))
            ;;

        esac

    done < "$EVENT_FILE"
}

########################################################
# BUILD REPORT
########################################################

report_build() {

    local START="$1"
    local END="$2"
    local TODAY="$3"

    REPORT_TMP="/tmp/vnpt-report.$$"

    report_stats "$START_SEC" "$END_SEC" "$TODAY" > "$REPORT_TMP"

    [ -s "$REPORT_TMP" ] || return 1

    grep -q '^NO_DATA$' "$REPORT_TMP" && {
        rm -f "$REPORT_TMP"
        return 2
    }

    TOTAL="$(sed -n 's/^TOTAL=//p' "$REPORT_TMP")"

    INTERNET_PCT="$(sed -n 's/^INTERNET_PCT=//p' "$REPORT_TMP")"
    WIFI_PCT="$(sed -n 's/^WIFI_PCT=//p' "$REPORT_TMP")"

    PING_AVG="$(sed -n 's/^PING_AVG=//p' "$REPORT_TMP")"
    PING_MAX="$(sed -n 's/^PING_MAX=//p' "$REPORT_TMP")"

    GW_AVG="$(sed -n 's/^GW_AVG=//p' "$REPORT_TMP")"
    GW_MAX="$(sed -n 's/^GW_MAX=//p' "$REPORT_TMP")"

    CF_AVG="$(sed -n 's/^CF_AVG=//p' "$REPORT_TMP")"
    CF_MAX="$(sed -n 's/^CF_MAX=//p' "$REPORT_TMP")"
    CF_OK="$(sed -n 's/^CF_OK=//p' "$REPORT_TMP")"

    GOOGLE_AVG="$(sed -n 's/^GOOGLE_AVG=//p' "$REPORT_TMP")"
    GOOGLE_MAX="$(sed -n 's/^GOOGLE_MAX=//p' "$REPORT_TMP")"
    GOOGLE_OK="$(sed -n 's/^GOOGLE_OK=//p' "$REPORT_TMP")"

    FB_AVG="$(sed -n 's/^FB_AVG=//p' "$REPORT_TMP")"
    FB_MAX="$(sed -n 's/^FB_MAX=//p' "$REPORT_TMP")"
    FB_OK="$(sed -n 's/^FB_OK=//p' "$REPORT_TMP")"

    TT_AVG="$(sed -n 's/^TT_AVG=//p' "$REPORT_TMP")"
    TT_MAX="$(sed -n 's/^TT_MAX=//p' "$REPORT_TMP")"
    TT_OK="$(sed -n 's/^TT_OK=//p' "$REPORT_TMP")"

    MEM_AVG="$(sed -n 's/^MEM_AVG=//p' "$REPORT_TMP")"
    MEM_MAX="$(sed -n 's/^MEM_MAX=//p' "$REPORT_TMP")"

    CPU_AVG="$(sed -n 's/^CPU_AVG=//p' "$REPORT_TMP")"
    CPU_MAX="$(sed -n 's/^CPU_MAX=//p' "$REPORT_TMP")"

    rm -f "$REPORT_TMP"

    report_events "$START_SEC" "$END_SEC" "$TODAY"

    MESSAGE="$REPORT_TITLE

📊 BÁO CÁO CHẤT LƯỢNG MẠNG
📅 $TODAY
⏱ $START - $END

📡 INTERNET
• Ổn định: ${INTERNET_PCT}%
• WiFi: ${WIFI_PCT}%
• Số mẫu: $TOTAL

📶 PING
• Trung bình: ${PING_AVG} ms
• Cao nhất: ${PING_MAX} ms

🌐 GATEWAY
• Trung bình: ${GW_AVG} ms
• Cao nhất: ${GW_MAX} ms

☁️ CLOUDFLARE
• Trung bình: ${CF_AVG} ms
• Cao nhất: ${CF_MAX} ms

🌍 GOOGLE
• Trung bình: ${GOOGLE_AVG} ms
• Cao nhất: ${GOOGLE_MAX} ms

📘 FACEBOOK
• Trung bình: ${FB_AVG} ms
• Cao nhất: ${FB_MAX} ms

🎵 TIKTOK
• Trung bình: ${TT_AVG} ms
• Cao nhất: ${TT_MAX} ms

🖥️ HỆ THỐNG
• RAM trung bình: ${MEM_AVG}%
• RAM cao nhất: ${MEM_MAX}%
• CPU Load TB: ${CPU_AVG}
• CPU Load max: ${CPU_MAX}

⚠️ SỰ KIỆN
• WAN Down: $WAN_DOWN
• WiFi Down: $WIFI_DOWN
• Internet Down: $INTERNET_DOWN
• Ping lỗi: $PING_DOWN
• Gateway lỗi: $GATEWAY_DOWN
• HTTP lỗi: $HTTP_DOWN
• DNS lỗi: $DNS_DOWN

⏱ Thời gian báo cáo: $(timestamp)"

    echo "$MESSAGE"
}

########################################################
# SEND REPORT
########################################################

report_send() {

    local START="$1"
    local END="$2"
    local TODAY

    TODAY="$(date '+%Y-%m-%d')"

    START_SEC="$(time_to_sec "$START")"
    END_SEC="$(time_to_sec "$END")"

    [ "$START_SEC" -lt "$END_SEC" ] || {
        echo "Lỗi: thời gian bắt đầu phải nhỏ hơn thời gian kết thúc"
        return 1
    }

    [ -f "$HISTORY_FILE" ] || {
        echo "Lỗi: không tìm thấy history/dashboard.csv"
        return 1
    }

    report_build "$START" "$END" "$TODAY"

    RET=$?

    case "$RET" in

        0)
            ;;

        2)
            echo "$REPORT_TITLE

⚠️ KHÔNG CÓ DỮ LIỆU

📅 $TODAY
⏱ $START - $END"

            return 1
            ;;

        *)
            echo "Lỗi: không tạo được báo cáo"
            return 1
            ;;

    esac
}

########################################################
# MAIN
########################################################

if [ "$#" -ne 2 ]
then
    echo "Usage: $0 HH:MM HH:MM"
    exit 1
fi

START="$1"
END="$2"

valid_time "$START" || {
    echo "Lỗi: START phải có dạng HH:MM"
    exit 1
}

valid_time "$END" || {
    echo "Lỗi: END phải có dạng HH:MM"
    exit 1
}

REPORT_MESSAGE="$(report_send "$START" "$END")"

RET=$?

if [ "$RET" -ne 0 ]
then
    exit "$RET"
fi

echo "$REPORT_MESSAGE"

telegram_send "$REPORT_MESSAGE"

RET=$?

exit "$RET"









