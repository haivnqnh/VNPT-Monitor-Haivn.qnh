
#!/bin/sh

BASE="/overlay/vnpt-monitor"
CONFIG="$BASE/config/monitor.conf"
OUT="$BASE/cache/service-quality.json"
LOCK="$BASE/cache/uplinktest.lock"

MODE="$1"

case "$MODE" in
    LAN|WIFI5G|AUTO) ;;
    *)
        exit 1
        ;;
esac

[ -f "$CONFIG" ] && . "$CONFIG"

TG_BOT_TOKEN="${TG_BOT_TOKEN:-}"
TG_CHAT_ID="${TG_CHAT_ID:-}"

[ -n "$TG_BOT_TOKEN" ] || exit 1
[ -n "$TG_CHAT_ID" ] || exit 1

SEND_URL="https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage"

send_message() {
    curl -sS --max-time 15 \
        -X POST \
        --data-urlencode "chat_id=$TG_CHAT_ID" \
        --data-urlencode "text=$1" \
        "$SEND_URL" >/dev/null 2>&1
}

# Prevent overlapping tests
if ! mkdir "$LOCK" 2>/dev/null; then
    send_message "⚠️ VNPT MONITOR

Đang có một Uplink Test chạy.
Vui lòng đợi bài test hiện tại hoàn tất."
    exit 0
fi

trap 'rmdir "$LOCK" 2>/dev/null' 0 1 2 15

case "$MODE" in
    LAN) LABEL="LAN TEST" ;;
    WIFI5G) LABEL="WIFI 5GHz TEST" ;;
    AUTO) LABEL="AUTO TEST" ;;
esac

send_message "🤖 VNPT MONITOR Haivn.QNH

🔄 Bắt đầu $LABEL
Đang kiểm tra chất lượng dịch vụ..."

# Run the existing Service Test engine
sh "$BASE/bin/service-test.sh" "$MODE" >/dev/null 2>&1
RC=$?

if [ "$RC" -ne 0 ] || [ ! -s "$OUT" ]; then
    send_message "❌ $LABEL thất bại.

Không tạo được kết quả Service Test.
Mã lỗi: $RC"
    exit 1
fi

SELECTED=$(jsonfilter -i "$OUT" -e '@.test_path.selected_mode' 2>/dev/null)
ACTIVE_PATH=$(jsonfilter -i "$OUT" -e '@.test_path.active_path' 2>/dev/null)
ACTIVE_IFACE=$(jsonfilter -i "$OUT" -e '@.test_path.active_interface' 2>/dev/null)
PATH_STATUS=$(jsonfilter -i "$OUT" -e '@.test_path.status' 2>/dev/null)
FALLBACK=$(jsonfilter -i "$OUT" -e '@.test_path.fallback' 2>/dev/null)
TIMESTAMP=$(jsonfilter -i "$OUT" -e '@.timestamp' 2>/dev/null)

TOTAL=$(grep -c '"service":' "$OUT" 2>/dev/null)
OK_COUNT=$(grep -c '"status":"OK"' "$OUT" 2>/dev/null)
ERROR_COUNT=$(grep -c '"status":"ERROR"' "$OUT" 2>/dev/null)
NO_UPLINK=$(grep -c '"status":"NO_UPLINK"' "$OUT" 2>/dev/null)

TOTAL="${TOTAL:-0}"
OK_COUNT="${OK_COUNT:-0}"
ERROR_COUNT="${ERROR_COUNT:-0}"
NO_UPLINK="${NO_UPLINK:-0}"

MESSAGE="🤖 VNPT MONITOR Haivn.QNH

✅ UPLINK TEST HOÀN TẤT

Chế độ: $SELECTED
Đường truyền: $ACTIVE_PATH
Interface: $ACTIVE_IFACE
Trạng thái uplink: $PATH_STATUS
Fallback: $FALLBACK

📊 KẾT QUẢ DỊCH VỤ
Tổng dịch vụ: $TOTAL
OK: $OK_COUNT
ERROR: $ERROR_COUNT
NO UPLINK: $NO_UPLINK

Thời gian: $TIMESTAMP"

send_message "$MESSAGE"

exit 0
