
#!/bin/sh

BASE="/overlay/vnpt-monitor"

# Load Test Path Manager and Service Test Engine
. "$BASE/lib/testpath.sh"
. "$BASE/lib/service-test.sh"

OUT="$BASE/cache/service-quality.json"
TMP="$OUT.tmp"

mkdir -p "$BASE/cache"

# Select uplink ONCE for the entire scan
REQUESTED_MODE="${1:-}"
testpath_select "$REQUESTED_MODE"
TP_RC=$?

if [ "$TP_RC" -ne 0 ]; then
    TEST_IFACE="NONE"
else
    TEST_IFACE="$TESTPATH_ACTIVE_IFACE"
fi

TEST_MODE="${TESTPATH_SELECTED_MODE:-INVALID}"
TEST_PATH="${TESTPATH_ACTIVE_PATH:-NONE}"
TEST_STATUS="${TESTPATH_STATUS:-CONFIG_ERROR}"
TEST_FALLBACK="${TESTPATH_FALLBACK:-0}"

# Write JSON result
{
    printf '{\n'
    printf '"timestamp":"%s",\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')"

    # Keep legacy uplink field for compatibility
    printf '"uplink":"%s",\n' \
        "$(json_escape "$TEST_IFACE")"

    # Test Path metadata for the whole scan
    printf '"test_path":{'
    printf '"selected_mode":"%s",' \
        "$(json_escape "$TEST_MODE")"
    printf '"active_path":"%s",' \
        "$(json_escape "$TEST_PATH")"
    printf '"active_interface":"%s",' \
        "$(json_escape "$TEST_IFACE")"
    printf '"status":"%s",' \
        "$(json_escape "$TEST_STATUS")"
    printf '"fallback":%s},\n' \
        "$TEST_FALLBACK"

    printf '"services":[\n'

    FIRST=1

    while IFS='|' read -r NAME GROUP URL
    do
        case "$NAME" in
            ""|\#*) continue ;;
        esac

        if [ "$FIRST" -eq 0 ]; then
            printf ',\n'
        fi
        FIRST=0

        service_test \
            "$NAME" \
            "$URL" \
            "$GROUP" \
            "$TEST_IFACE" \
            "$TEST_MODE" \
            "$TEST_PATH" \
            "$TEST_FALLBACK"

    done < "$BASE/config/services.conf"

    printf '\n]\n}\n'
} > "$TMP"

if [ ! -s "$TMP" ]; then
    rm -f "$TMP"
    echo "ERROR: empty service quality result"
    exit 1
fi

mv "$TMP" "$OUT" || {
    echo "ERROR: cannot publish service quality result"
    exit 1
}

echo "$OUT"
