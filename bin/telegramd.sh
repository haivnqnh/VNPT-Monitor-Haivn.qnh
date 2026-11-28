#!/bin/sh

########################################################
# VNPT Monitor Core
# Telegram Command Listener
# Phase 2 - /status
########################################################

BASE="/overlay/vnpt-monitor"
CONFIG="$BASE/config"

DASHBOARD="$BASE/cache/dashboard.json"
OFFSET_FILE="$BASE/cache/telegram.offset"
COMMAND_LOG="$BASE/history/telegram_commands.log"

[ -f "$CONFIG/monitor.conf" ] && . "$CONFIG/monitor.conf"

mkdir -p "$BASE/cache"
mkdir -p "$BASE/history"

TG_ENABLE="${TG_ENABLE:-0}"
TG_BOT_TOKEN="${TG_BOT_TOKEN:-}"
TG_CHAT_ID="${TG_CHAT_ID:-}"

API_URL="https://api.telegram.org/bot${TG_BOT_TOKEN}/getUpdates"
SEND_URL="https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage"

########################################################
# CHECK CONFIG
########################################################

[ "$TG_ENABLE" = "1" ] || exit 1
[ -n "$TG_BOT_TOKEN" ] || exit 1
[ -n "$TG_CHAT_ID" ] || exit 1

########################################################
# READ JSON FIELD
########################################################

json_value() {
    KEY="$1"

    sed -n "s/.*\"$KEY\":\"\([^\"]*\)\".*/\1/p" \
        "$DASHBOARD" | head -1
}

json_number() {
    KEY="$1"

    sed -n "s/.*\"$KEY\":\([0-9.\-]*\).*/\1/p" \
        "$DASHBOARD" | head -1
}

########################################################
# SEND TELEGRAM
########################################################

send_message() {

    MESSAGE="$1"
    KEYBOARD="$2"

    [ -n "$MESSAGE" ] || return 1

    if [ -n "$KEYBOARD" ]; then

        curl -sS \
            --max-time 15 \
            -X POST \
            --data-urlencode "chat_id=${TG_CHAT_ID}" \
            --data-urlencode "text=${MESSAGE}" \
            --data-urlencode "reply_markup=${KEYBOARD}" \
            "$SEND_URL" >/dev/null 2>&1

    else

        curl -sS \
            --max-time 15 \
            -X POST \
            --data-urlencode "chat_id=${TG_CHAT_ID}" \
            --data-urlencode "text=${MESSAGE}" \
            "$SEND_URL" >/dev/null 2>&1

    fi
}

########################################################
# STATUS REPORT
########################################################

send_status() {

    [ -f "$DASHBOARD" ] || return 1

    TIMESTAMP="$(
        sed -n 's/.*"timestamp":"\([^"]*\)".*/\1/p' \
            "$DASHBOARD" | head -1
    )"

    WAN_DOWN="$(cat "$BASE/cache/uplink/lan.down_count" 2>/dev/null)"
    WAN_UP="$(cat "$BASE/cache/uplink/lan.up_count" 2>/dev/null)"

    WIFI_DOWN="$(cat "$BASE/cache/uplink/wifi.down_count" 2>/dev/null)"
    WIFI_UP="$(cat "$BASE/cache/uplink/wifi.up_count" 2>/dev/null)"

    WAN_DOWN="${WAN_DOWN:-0}"
    WAN_UP="${WAN_UP:-0}"
    WIFI_DOWN="${WIFI_DOWN:-0}"
    WIFI_UP="${WIFI_UP:-0}"

    INTERNET_STATUS="$(
        sed -n '/"internet":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    WIFI_STATUS="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    PING="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    JITTER="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"jitter":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    LOSS="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"loss":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    GATEWAY="$(
        sed -n '/"gateway":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    CF="$(
        sed -n '/"cloudflare":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    GOOGLE="$(
        sed -n '/"google":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    FACEBOOK="$(
        sed -n '/"facebook":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    TIKTOK="$(
        sed -n '/"tiktok":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    SSID="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"ssid":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    RX="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"rx_rate":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    TX="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"tx_rate":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    MEMORY="$(
        sed -n '/"memory":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"usage":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    LOAD="$(
        sed -n '/"cpu":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"load1":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    MESSAGE="🤖 VNPT MONITOR Haivn.QNH

📊 TRẠNG THÁI HIỆN TẠI

🌐 Internet : $INTERNET_STATUS
📶 WiFi : $WIFI_STATUS

⚠️ WAN Down : $WAN_DOWN
🔄 WAN Up   : $WAN_UP
⚠️ WiFi Down: $WIFI_DOWN
🔄 WiFi Up  : $WIFI_UP

📡 Ping : ${PING} ms
⚡ Jitter : ${JITTER} ms
📦 Packet Loss : ${LOSS}%

🌐 Gateway : $GATEWAY

☁️ Cloudflare : ${CF} ms
🌍 Google : ${GOOGLE} ms
📘 Facebook : ${FACEBOOK} ms
🎵 TikTok : ${TIKTOK} ms

📶 WiFi : $SSID
⬇️ RX : ${RX} Mbps
⬆️ TX : ${TX} Mbps

💾 Memory : ${MEMORY}%
⚙️ Load : ${LOAD}

🕐 Cập nhật : $TIMESTAMP"

    send_message "$MESSAGE"
}
########################################################
# WIFI STATUS
########################################################

send_wifi() {

    [ -f "$DASHBOARD" ] || return 1

    SSID="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"ssid":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    INTERFACE="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"interface":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    CHANNEL="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"channel":\([0-9]*\).*/\1/p' |
        head -1
    )"

    FREQUENCY="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"frequency":\([0-9]*\).*/\1/p' |
        head -1
    )"

    HT="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"ht":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    TX="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"tx_rate":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    RX="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"rx_rate":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    NOISE="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"noise":\(-\{0,1\}[0-9.]*\).*/\1/p' |
        head -1
    )"

    STATUS="$(
        sed -n '/"wifi":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    TIMESTAMP="$(
        sed -n 's/.*"timestamp":"\([^"]*\)".*/\1/p' \
            "$DASHBOARD" | head -1
    )"

    MESSAGE="VNPT MONITOR Haivn.QNH

WIFI

SSID : $SSID
Interface : $INTERFACE

Channel : $CHANNEL
Frequency : ${FREQUENCY} MHz
Mode : $HT

RX : ${RX} Mbps
TX : ${TX} Mbps
Noise : ${NOISE} dBm

Status : $STATUS

Cap nhat : $TIMESTAMP"

    send_message "$MESSAGE"
}
########################################################
# INTERNET STATUS
########################################################

send_internet() {

    [ -f "$DASHBOARD" ] || return 1

    TIMESTAMP="$(
        sed -n 's/.*"timestamp":"\([^"]*\)".*/\1/p' \
            "$DASHBOARD" | head -1
    )"

    INTERNET_STATUS="$(
        sed -n '/"internet":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    PING="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    JITTER="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"jitter":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    LOSS="$(
        sed -n '/"ping":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"loss":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    GATEWAY="$(
        sed -n '/"gateway":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"status":"\([^"]*\)".*/\1/p' |
        head -1
    )"

    CF="$(
        sed -n '/"cloudflare":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    GOOGLE="$(
        sed -n '/"google":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"latency":\([0-9.]*\).*/\1/p' |
        head -1
    )"

    FACEBOOK="$(
        sed -n '/"facebook":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"code":\([0-9]*\).*/\1/p' |
        head -1
    )"

    TIKTOK="$(
        sed -n '/"tiktok":{/,/^}/p' "$DASHBOARD" |
        sed -n 's/.*"code":\([0-9]*\).*/\1/p' |
        head -1
    )"

    MESSAGE="VNPT MONITOR Haivn.QNH

INTERNET

Trang thai : $INTERNET_STATUS

Ping : ${PING} ms
Jitter : ${JITTER} ms
Packet Loss : ${LOSS}%

Gateway : $GATEWAY

Cloudflare : ${CF} ms
Google : ${GOOGLE} ms

Facebook : HTTP ${FACEBOOK}
TikTok : HTTP ${TIKTOK}

Cap nhat : $TIMESTAMP"

    send_message "$MESSAGE"
}
########################################################
# EVENTS
########################################################

send_events() {

    EVENTS_FILE="$BASE/history/events.log"

    [ -f "$EVENTS_FILE" ] || {
        send_message "VNPT MONITOR Haivn.QNH

📋 SỰ KIỆN GẦN NHẤT

Không tìm thấy dữ liệu sự kiện."
        return 1
    }

    EVENTS_TEXT="$(
        tail -10 "$EVENTS_FILE" | awk '
        {
            line=$0

            timestamp=line
            sub(/^.*"timestamp":"/, "", timestamp)
            sub(/".*$/, "", timestamp)

            type=line
            sub(/^.*"type":"/, "", type)
            sub(/".*$/, "", type)

            severity=line
            sub(/^.*"severity":"/, "", severity)
            sub(/".*$/, "", severity)
            gsub(/^[ \t]+|[ \t]+$/, "", severity)

            status=line
            sub(/^.*"status":"/, "", status)
            sub(/".*$/, "", status)

            message=line
            sub(/^.*"message":"/, "", message)
            sub(/".*$/, "", message)

            time=timestamp
            sub(/^.* /, "", time)

            if (severity == "ERROR" && status == "ACTIVE") {
                icon="🔴"
                label="LỖI"
            }
            else if (severity == "INFO" && status == "RECOVERED") {
                icon="🔵"
                label="ĐÃ KHÔI PHỤC"
            }
            else if (severity == "WARNING" && status == "ACTIVE") {
                icon="🟠"
                label="CẢNH BÁO"
            }
            else {
                icon="ℹ️"
                label=status
            }

            printf "%s %s\n%s — %s\n%s\n\n",
                   icon, type, time, label, message
        }'
    )"

    if [ -z "$EVENTS_TEXT" ]; then
        send_message "VNPT MONITOR Haivn.QNH

📋 SỰ KIỆN GẦN NHẤT

Không có sự kiện."

        return 0
    fi

    MESSAGE="VNPT MONITOR Haivn.QNH

📋 SỰ KIỆN GẦN NHẤT

${EVENTS_TEXT}"

    send_message "$MESSAGE"
}
send_clear() {

    rm -f "$BASE/history/events.log"
    rm -f "$BASE/history/dashboard.csv"

    rm -f "$BASE/cache/uplink/lan.down_count"
    rm -f "$BASE/cache/uplink/lan.up_count"
    rm -f "$BASE/cache/uplink/wifi.down_count"
    rm -f "$BASE/cache/uplink/wifi.up_count"

    printf "0" > "$BASE/cache/uplink/lan.fail"
    printf "0" > "$BASE/cache/uplink/wifi.fail"

    printf "UP" > "$BASE/cache/uplink/lan.state"
    printf "UP" > "$BASE/cache/uplink/wifi.state"

    printf "OK" > "$BASE/cache/event_internet.state"
    printf "OK" > "$BASE/cache/event_ping.state"
    printf "OK" > "$BASE/cache/event_gateway.state"
    printf "OK" > "$BASE/cache/event_dns.state"
    printf "OK" > "$BASE/cache/event_http.state"
    printf "OK" > "$BASE/cache/event_wifi.state"

    send_message "VNPT MONITOR Haivn.QNH

🧹 CLEAR TEST LOG

Đã xóa dữ liệu phiên test cũ.

📊 Events      : 0
📈 History     : 0
⚠️ WAN Down   : 0
🔄 WAN Up     : 0
⚠️ WiFi Down  : 0
🔄 WiFi Up    : 0

✅ Sẵn sàng bắt đầu phiên test mới."
}
########################################################
# OFFSET
########################################################

OFFSET=0

if [ -f "$OFFSET_FILE" ]; then
    OFFSET="$(cat "$OFFSET_FILE" 2>/dev/null)"
fi

case "$OFFSET" in
    ''|*[!0-9]*)
        OFFSET=0
        ;;
esac

########################################################
# POLL TELEGRAM
########################################################

RESPONSE="$(
    curl -sS \
        --max-time 15 \
        --get \
        --data-urlencode "offset=$OFFSET" \
        --data-urlencode "timeout=10" \
        --data-urlencode 'allowed_updates=["message"]' \
        "$API_URL" 2>/dev/null
)"

[ -n "$RESPONSE" ] || exit 1

########################################################
# UPDATE ID
########################################################

UPDATE_ID="$(
    printf '%s\n' "$RESPONSE" |
    sed -n 's/.*"update_id":\([0-9][0-9]*\).*/\1/p' |
    head -1
)"

[ -n "$UPDATE_ID" ] || exit 0

NEXT_OFFSET=$((UPDATE_ID + 1))
echo "$NEXT_OFFSET" > "$OFFSET_FILE"

########################################################
# CHAT ID
########################################################

CHAT_ID="$(
    printf '%s\n' "$RESPONSE" |
    sed -n 's/.*"chat":{"id":\(-*[0-9][0-9]*\).*/\1/p' |
    head -1
)"

########################################################
# TEXT
########################################################

TEXT="$(
    printf '%s\n' "$RESPONSE" |
    sed -n 's/.*"text":"\([^"]*\)".*/\1/p' |
    head -1
)"

########################################################
# LOG
########################################################

printf '%s CHAT_ID=%s TEXT=%s\n' \
    "$(date '+%Y-%m-%d %H:%M:%S')" \
    "$CHAT_ID" \
    "$TEXT" >> "$COMMAND_LOG"

########################################################
# CHAT SECURITY
########################################################

[ "$CHAT_ID" = "$TG_CHAT_ID" ] || exit 0

########################################################
# COMMAND
########################################################

case "$TEXT" in

    /uplinktest)
        KEYBOARD='{
            "keyboard":[
                [{"text":"LAN TEST"}],
                [{"text":"WIFI TEST"}],
                [{"text":"AUTO TEST"}],
                [{"text":"/help"}]
            ],
            "resize_keyboard":true,
            "one_time_keyboard":true
        }'

        send_message "🤖 VNPT MONITOR Haivn.QNH

CHON UPLINK TEST:

LAN TEST - Kiem tra qua uplink LAN
WIFI TEST - Kiem tra qua WiFi 5GHz
AUTO TEST - Uu tien LAN, du phong WiFi" "$KEYBOARD"
        ;;

    "LAN TEST")
        sh "$BASE/bin/uplinktest-worker.sh" LAN >/dev/null 2>&1 &
        ;;

    "WIFI TEST")
        sh "$BASE/bin/uplinktest-worker.sh" WIFI5G >/dev/null 2>&1 &
        ;;

    "AUTO TEST")
        sh "$BASE/bin/uplinktest-worker.sh" AUTO >/dev/null 2>&1 &
        ;;


    /status)
        send_status
        ;;
    /events)
        send_events
        ;;
    /internet)
        send_internet
        ;;
    /wifi)
        send_wifi
        ;;
    /clear)
        send_clear
        ;;    
    /help)

    KEYBOARD='{
        "keyboard":[
            [
                {"text":"/status"},
                {"text":"/internet"}
            ],
            [
                {"text":"/wifi"},
                {"text":"/events"}
            ],
            [
                {"text":"/report"},
                {"text":"/help"}
            ],
            [    
                {"text":"/clear"},
                {"text":"/uplinktest"}
            ]
        ],
        "resize_keyboard":true,
        "one_time_keyboard":false
    }'

    send_message "VNPT MONITOR Haivn.QNH

CHON CHUC NANG:

/status - Xem trang thai he thong
/internet - Kiem tra chat luong Internet
/wifi - Kiem tra WiFi
/events - Xem cac su kien gan nhat
/report - Tao bao cao Telegram /report HH:MM HH:MM
/clear - Xoa du lieu phien test
/uplinktest - Kiem tra chat luong dich vu theo uplink
/help - Xem danh sach lenh" "$KEYBOARD"

    ;;

    "/report "*)
        REPORT_ARGS="${TEXT#/report }"

        START="${REPORT_ARGS%% *}"
        END="${REPORT_ARGS#* }"

        if [ "$START" = "$END" ] || [ -z "$START" ] || [ -z "$END" ]; then
            send_message "VNPT MONITOR

Su dung:
/report HH:MM HH:MM

Vi du:
/report 11:00 13:00"

            exit 0
        fi

        "$BASE/bin/report.sh" "$START" "$END"

        ;;

    *)
        send_message "VNPT MONITOR

Lenh khong hop le.

Gõ /help de xem danh sach lenh."
        ;;

esac

exit 0