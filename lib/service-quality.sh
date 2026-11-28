#!/bin/sh

########################################################
# VNPT Monitor Core
# Service Quality Engine v2
#
# Quick Scan : ~60 giây
# Full Scan  : ~5 phút
#
# Không chạy ping liên tục mỗi 5 giây.
#
# Output/cache: tiếng Việt
########################################################

BASE="/overlay/vnpt-monitor"

# Service Quality config
. "$BASE/config/service-quality.conf"
. "$BASE/lib/uplink.sh"

# Uplink selector
. "$BASE/lib/uplink.sh"

SQ_CACHE="$BASE/cache/service-quality"

mkdir -p "$SQ_CACHE"

########################################################
# CẤU HÌNH
########################################################

# Sử dụng cấu hình RTT từ config/service-quality.conf
# Không ghi đè SQ_RTT_COUNT / SQ_PING_TIMEOUT tại đây

SQ_QUICK_DURATION=60
SQ_FULL_DURATION=300

########################################################
# DANH SÁCH DỊCH VỤ
########################################################

SQ_DOMESTIC_SERVICES='
Lazada|lazada.vn
Shopee|shopee.vn
Grab|grab.com
Tiki|tiki.vn
Zalo|zalo.me
'

SQ_INTERNATIONAL_SERVICES='
Facebook|facebook.com
Instagram|instagram.com
Telegram|telegram.org
X|x.com
Discord|discord.com
WhatsApp|whatsapp.com
AWS|aws.amazon.com
Google Cloud|cloud.google.com
Azure|azure.microsoft.com
Cloudflare|cloudflare.com
ChatGPT|chatgpt.com
iCloud|icloud.com
Claude|claude.ai
Grok|grok.com
Gemini|gemini.google.com
DeepSeek|deepseek.com
YouTube|youtube.com
Netflix|netflix.com
Spotify|spotify.com
TikTok|tiktok.com
Twitch|twitch.tv
SoundCloud|soundcloud.com
GitHub|github.com
GitLab|gitlab.com
Docker Hub|hub.docker.com
Google|google.com
Wikipedia|wikipedia.org
'

########################################################
# BIẾN KẾT QUẢ
########################################################

SQ_SCORE=0
SQ_STATUS="CHƯA ĐỦ DỮ LIỆU"

SQ_DOMESTIC_SCORE=0
SQ_DOMESTIC_STATUS="CHƯA ĐỦ DỮ LIỆU"

SQ_INTERNATIONAL_SCORE=0
SQ_INTERNATIONAL_STATUS="CHƯA ĐỦ DỮ LIỆU"

SQ_DOMESTIC_AVG=0
SQ_INTERNATIONAL_AVG=0

SQ_DOMESTIC_JITTER=0
SQ_INTERNATIONAL_JITTER=0

SQ_DOMESTIC_LOSS=0
SQ_INTERNATIONAL_LOSS=0

SQ_LATENCY_SPREAD=0

SQ_DEGRADED_COUNT=0
SQ_FAILED_COUNT=0

SQ_BEST_SERVICE=""
SQ_WORST_SERVICE=""

SQ_ROUTE_DIVERGENCE="NO"
SQ_ROUTE_LEVEL="NONE"

SQ_MESSAGE="Chưa đủ dữ liệu"

########################################################
# SỐ
########################################################

sq_num() {
    case "$1" in
        ''|*[!0-9.]*) echo 0 ;;
        *) echo "$1" ;;
    esac
}

########################################################
# TRẠNG THÁI
########################################################

sq_status_text() {

    S="$(sq_num "$1")"

    if [ "$S" -ge 90 ]; then
        echo "TỐT"
    elif [ "$S" -ge 75 ]; then
        echo "KHÁ"
    elif [ "$S" -ge 60 ]; then
        echo "TRUNG BÌNH"
    elif [ "$S" -ge 40 ]; then
        echo "KÉM"
    else
        echo "RẤT KÉM"
    fi
}

########################################################
# ĐIỂM LATENCY
########################################################

sq_latency_score() {
    L="$(sq_num "$1")"
    awk -v l="$L" 'BEGIN {
        if (l <= 30) s=100
        else if (l <= 60) s=90
        else if (l <= 100) s=75
        else if (l <= 150) s=60
        else if (l <= 250) s=40
        else if (l <= 400) s=20
        else s=0
        printf "%d\n", s
    }'
}

########################################################
# ABS
########################################################

sq_abs_diff() {

    awk -v a="$(sq_num "$1")" -v b="$(sq_num "$2")" '
    BEGIN {
        d=a-b
        if (d < 0) d=-d
        printf "%d", d + 0.5
    }'
}

########################################################
# AVG
########################################################

sq_average() {

    awk '
    {
        if ($1 != "") {
            sum += $1
            n++
        }
    }
    END {
        if (n > 0)
            printf "%d", sum/n + 0.5
        else
            print 0
    }'
}

########################################################
# ESCAPE JSON
########################################################

sq_json_escape() {

    printf '%s' "$1" |
    sed 's/\\/\\\\/g; s/"/\\"/g'
}

########################################################
########################################################
# PROBE MỘT HOST
#
# Output:
# latency|jitter|loss|score|status|icmp_status|https_status
########################################################

sq_probe() {
    HOST="$1"

    if [ -z "$HOST" ]; then
        echo "0|0|0|0|THẤT BẠI|UNAVAILABLE|NOT_CHECKED"
        return
    fi

    SERVICE_UPLINK="$(get_service_uplink)"

    if [ "$SERVICE_UPLINK" = "NONE" ]; then
        echo "0|0|0|0|NO_UPLINK|UNAVAILABLE|NOT_CHECKED"
        return
    fi

    RAW="$(
        ping \
            -I "$SERVICE_UPLINK" \
            -c "$SQ_RTT_COUNT" \
            -W "$SQ_PING_TIMEOUT" \
            "$HOST" 2>/dev/null
    )"

    LAT="$(printf "%s\n" "$RAW" |
        grep "min/avg/max" |
        sed "s/.*=//" |
        cut -d "/" -f2 |
        sed "s/^[[:space:]]*//")"

    # Chỉ coi ICMP hợp lệ khi có RTT trung bình lớn hơn 0.
    if [ -n "$LAT" ] && awk -v a="$LAT" 'BEGIN { exit !(a > 0) }'
    then
        LOSS="$(printf "%s\n" "$RAW" |
            grep "packet loss" |
            sed "s/.*,//; s/%.*//; s/[^0-9.]//g")"

        [ -z "$LOSS" ] && LOSS=0

        TIMES="$(
            printf "%s\n" "$RAW" |
            sed -n 's/.*time[=<]\([0-9.]*\).*/\1/p'
        )"

        JITTER_SUM=0
        JITTER_COUNT=0
        PREV=""

        for T in $TIMES
        do
            if [ -n "$PREV" ]; then
                DIFF="$(awk -v a="$T" -v b="$PREV" '
                    BEGIN {
                        d=a-b
                        if (d < 0) d=-d
                        printf "%.3f", d
                    }')"

                JITTER_SUM="$(awk -v a="$JITTER_SUM" -v b="$DIFF" '
                    BEGIN { printf "%.3f", a+b }
                ')"

                JITTER_COUNT=$((JITTER_COUNT + 1))
            fi

            PREV="$T"
        done

        if [ "$JITTER_COUNT" -gt 0 ]; then
            JITTER="$(awk -v sum="$JITTER_SUM" -v count="$JITTER_COUNT" '
                BEGIN { printf "%.3f", sum/count }
            ')"
        else
            JITTER=0
        fi

        SCORE="$(sq_latency_score "$LAT")"

        if [ "$LOSS" -ge 100 ] 2>/dev/null; then
            SCORE=0
        elif [ "$LOSS" -gt 0 ] 2>/dev/null; then
            PENALTY="$(printf "%s\n" "$LOSS" | sed "s/\..*//")"
            PENALTY=$((PENALTY * 3))
            [ "$PENALTY" -gt 50 ] && PENALTY=50
            SCORE=$((SCORE - PENALTY))
            [ "$SCORE" -lt 0 ] && SCORE=0
        fi

        STATUS="$(sq_status_text "$SCORE")"
        echo "$LAT|$JITTER|$LOSS|$SCORE|$STATUS|OK|NOT_CHECKED"
        return
    fi

    # ICMP không có mẫu hợp lệ: kiểm tra HTTPS qua cùng uplink.
    SQ_HTTPS_CONNECT_TIMEOUT=3
    SQ_HTTPS_TOTAL_TIMEOUT=6

    HTTP_CODE="$(
        curl -4 -sS \
            --interface "$SERVICE_UPLINK" \
            --connect-timeout "$SQ_HTTPS_CONNECT_TIMEOUT" \
            --max-time "$SQ_HTTPS_TOTAL_TIMEOUT" \
            -L -o /dev/null \
            -w '%{http_code}' \
            "https://$HOST/" 2>/dev/null
    )"
    CURL_RC=$?

    case "$HTTP_CODE" in
        [1-5][0-9][0-9])
            if [ "$CURL_RC" -eq 0 ]; then
                echo "0|0|0|0|ICMP_UNAVAILABLE|UNAVAILABLE|OK"
            else
                echo "0|0|0|0|SERVICE_ERROR|UNAVAILABLE|ERROR"
            fi
            ;;
        *)
            echo "0|0|0|0|SERVICE_ERROR|UNAVAILABLE|ERROR"
            ;;
    esac
}
# RESET CACHE
########################################################

sq_reset_cache() {

    rm -f "$SQ_CACHE/results"

    : > "$SQ_CACHE/results"

    printf '%s\n' "0" > "$SQ_CACHE/diem_noi_dia"
    printf '%s\n' "0" > "$SQ_CACHE/diem_quoc_te"
    printf '%s\n' "0" > "$SQ_CACHE/diem_tong"

    printf '%s\n' "0" > "$SQ_CACHE/do_tre_noi_dia"
    printf '%s\n' "0" > "$SQ_CACHE/do_tre_quoc_te"

    printf '%s\n' "0" > "$SQ_CACHE/jitter_noi_dia"
    printf '%s\n' "0" > "$SQ_CACHE/jitter_quoc_te"

    printf '%s\n' "0" > "$SQ_CACHE/mat_goi_noi_dia"
    printf '%s\n' "0" > "$SQ_CACHE/mat_goi_quoc_te"

    printf '%s\n' "0" > "$SQ_CACHE/so_dich_vu_suy_giam"
    printf '%s\n' "0" > "$SQ_CACHE/so_dich_vu_loi"

    printf '%s\n' "" > "$SQ_CACHE/dich_vu_tot_nhat"
    printf '%s\n' "" > "$SQ_CACHE/dich_vu_kem_nhat"

    printf '%s\n' "0" > "$SQ_CACHE/do_chech_do_tre"

    printf '%s\n' "CHƯA ĐỦ DỮ LIỆU" > \
        "$SQ_CACHE/trang_thai_tong"

    printf '%s\n' "CHƯA ĐỦ DỮ LIỆU" > \
        "$SQ_CACHE/muc_do_phan_hoa"

    printf '%s\n' "Chưa đủ dữ liệu" > \
        "$SQ_CACHE/thong_bao_phan_tich"
}

########################################################
########################################################
# PHÂN TÍCH NHÓM
########################################################

sq_group_analyze() {

    GROUP="$1"
    SERVICES="$2"

    if [ "$GROUP" = "NOI_DIA" ]; then
        SQ_DOMESTIC_SCORE_VALID=0
    else
        SQ_INTERNATIONAL_SCORE_VALID=0
    fi
    SERVICES="$2"

    TOTAL_LAT=0
    TOTAL_JITTER=0
    TOTAL_LOSS=0
    TOTAL_SCORE=0

    VALID_COUNT=0
    SCORE_COUNT=0

    BEST_LAT=999999
    BEST_NAME=""

    WORST_LAT=-1
    WORST_NAME=""

    while IFS='|' read -r NAME HOST
    do
        [ -z "$NAME" ] && continue
        [ -z "$HOST" ] && continue

        RESULT="$(sq_probe "$HOST")"

        LAT="$(echo "$RESULT" | cut -d'|' -f1)"
        JITTER="$(echo "$RESULT" | cut -d'|' -f2)"
        LOSS="$(echo "$RESULT" | cut -d'|' -f3)"
        SCORE="$(echo "$RESULT" | cut -d'|' -f4)"
        STATUS="$(echo "$RESULT" | cut -d'|' -f5)"
        ICMP_STATUS="$(echo "$RESULT" | cut -d'|' -f6)"
        HTTPS_STATUS="$(echo "$RESULT" | cut -d'|' -f7)"

        SERVICE_UPLINK="$(get_service_uplink)"

        echo "$GROUP|$NAME|$LAT|$JITTER|$LOSS|$SCORE|$STATUS|$SERVICE_UPLINK|$ICMP_STATUS|$HTTPS_STATUS" \
            >> "$SQ_CACHE/results"

        if [ "$ICMP_STATUS" = "OK" ] &&
           awk -v a="$LAT" 'BEGIN { exit !(a > 0) }'
        then
            VALID_COUNT=$((VALID_COUNT + 1))
            SCORE_COUNT=$((SCORE_COUNT + 1))

            TOTAL_LAT="$(awk -v a="$TOTAL_LAT" -v b="$LAT" \
                'BEGIN { printf "%.3f", a+b }')"

            TOTAL_JITTER="$(awk -v a="$TOTAL_JITTER" -v b="$JITTER" \
                'BEGIN { printf "%.3f", a+b }')"

            TOTAL_LOSS="$(awk -v a="$TOTAL_LOSS" -v b="$LOSS" \
                'BEGIN { printf "%.3f", a+b }')"

            TOTAL_SCORE=$((TOTAL_SCORE + SCORE))

            if awk -v a="$LAT" -v b="$BEST_LAT" \
                'BEGIN { exit !(a < b) }'
            then
                BEST_LAT="$LAT"
                BEST_NAME="$NAME"
            fi

            if awk -v a="$LAT" -v b="$WORST_LAT" \
                'BEGIN { exit !(a > b) }'
            then
                WORST_LAT="$LAT"
                WORST_NAME="$NAME"
            fi

            if [ "$SCORE" -lt 60 ] 2>/dev/null; then
                SQ_DEGRADED_COUNT=$((SQ_DEGRADED_COUNT + 1))
            fi

        elif [ "$HTTPS_STATUS" = "ERROR" ]; then
            # Dịch vụ thất bại cả ICMP và HTTPS: tính điểm 0.
            SCORE_COUNT=$((SCORE_COUNT + 1))
            SQ_FAILED_COUNT=$((SQ_FAILED_COUNT + 1))
        fi

    done <<EOF_SERVICES
$SERVICES
EOF_SERVICES

    if [ "$VALID_COUNT" -gt 0 ]; then
        AVG_LAT="$(awk -v a="$TOTAL_LAT" -v b="$VALID_COUNT" \
            'BEGIN { printf "%.3f", a/b }')"

        AVG_JITTER="$(awk -v a="$TOTAL_JITTER" -v b="$VALID_COUNT" \
            'BEGIN { printf "%.3f", a/b }')"

        AVG_LOSS="$(awk -v a="$TOTAL_LOSS" -v b="$VALID_COUNT" \
            'BEGIN { printf "%.3f", a/b }')"
    else
        AVG_LAT=0
        AVG_JITTER=0
        AVG_LOSS=0
    fi

    if [ "$SCORE_COUNT" -gt 0 ]; then
        AVG_SCORE="$(awk -v a="$TOTAL_SCORE" -v b="$SCORE_COUNT" \
            'BEGIN { printf "%d", a/b + 0.5 }')"

        AVG_STATUS="$(sq_status_text "$AVG_SCORE")"
        SCORE_VALID=1
    else
        AVG_SCORE=0
        AVG_STATUS="CHƯA ĐỦ DỮ LIỆU"
        SCORE_VALID=0
    fi

    if [ "$GROUP" = "NOI_DIA" ]; then
        SQ_DOMESTIC_AVG="$AVG_LAT"
        SQ_DOMESTIC_JITTER="$AVG_JITTER"
        SQ_DOMESTIC_LOSS="$AVG_LOSS"
        SQ_DOMESTIC_SCORE="$AVG_SCORE"
        SQ_DOMESTIC_STATUS="$AVG_STATUS"
        SQ_DOMESTIC_SCORE_VALID="$SCORE_VALID"
    else
        SQ_INTERNATIONAL_AVG="$AVG_LAT"
        SQ_INTERNATIONAL_JITTER="$AVG_JITTER"
        SQ_INTERNATIONAL_LOSS="$AVG_LOSS"
        SQ_INTERNATIONAL_SCORE="$AVG_SCORE"
        SQ_INTERNATIONAL_STATUS="$AVG_STATUS"
        SQ_INTERNATIONAL_SCORE_VALID="$SCORE_VALID"
    fi

    if [ -n "$BEST_NAME" ]; then
        if [ -z "$SQ_BEST_LAT" ] ||
           awk -v a="$BEST_LAT" -v b="$SQ_BEST_LAT" \
               'BEGIN { exit !(a < b) }'
        then
            SQ_BEST_LAT="$BEST_LAT"
            SQ_BEST_SERVICE="$BEST_NAME"
        fi
    fi

    if [ -n "$WORST_NAME" ]; then
        if [ -z "$SQ_WORST_LAT" ] ||
           awk -v a="$WORST_LAT" -v b="$SQ_WORST_LAT" \
               'BEGIN { exit !(a > b) }'
        then
            SQ_WORST_LAT="$WORST_LAT"
            SQ_WORST_SERVICE="$WORST_NAME"
        fi
    fi
}
########################################################
########################################################
# PHÂN TÍCH CHÉO
########################################################

sq_cross_analyze() {

    DOMESTIC_VALID="${SQ_DOMESTIC_SCORE_VALID:-0}"
    INTERNATIONAL_VALID="${SQ_INTERNATIONAL_SCORE_VALID:-0}"

    SQ_LATENCY_SPREAD=0
    SQ_ROUTE_DIVERGENCE="UNKNOWN"

    if [ "$DOMESTIC_VALID" = "1" ] &&
       [ "$INTERNATIONAL_VALID" = "1" ]; then

        SQ_SCORE="$(printf "%s\n" \
            "$SQ_DOMESTIC_SCORE" \
            "$SQ_INTERNATIONAL_SCORE" | sq_average)"

        SQ_STATUS="$(sq_status_text "$SQ_SCORE")"

        SQ_LATENCY_SPREAD="$(sq_abs_diff \
            "$SQ_DOMESTIC_AVG" "$SQ_INTERNATIONAL_AVG")"

        if [ "$SQ_LATENCY_SPREAD" -ge 100 ]; then

            SQ_ROUTE_DIVERGENCE="YES"

            if [ "$SQ_LATENCY_SPREAD" -ge 250 ]; then
                SQ_ROUTE_LEVEL="CAO"
            else
                SQ_ROUTE_LEVEL="TRUNG BÌNH"
            fi

            if [ "$SQ_INTERNATIONAL_SCORE" -lt "$SQ_DOMESTIC_SCORE" ]; then
                SQ_MESSAGE="Chất lượng quốc tế thấp hơn đáng kể so với nội địa"
            else
                SQ_MESSAGE="Chất lượng nội địa thấp hơn đáng kể so với quốc tế"
            fi

        else
            SQ_ROUTE_DIVERGENCE="NO"
            SQ_ROUTE_LEVEL="KHÔNG ĐÁNG KỂ"
            SQ_MESSAGE="Chưa phát hiện sự phân hóa đáng kể giữa nội địa và quốc tế"
        fi

    elif [ "$DOMESTIC_VALID" = "1" ]; then

        SQ_SCORE="$SQ_DOMESTIC_SCORE"
        SQ_STATUS="$SQ_DOMESTIC_STATUS"
        SQ_ROUTE_LEVEL="CHƯA ĐỦ DỮ LIỆU"
        SQ_MESSAGE="Chỉ nhóm nội địa có đủ dữ liệu; chưa thể so sánh hai nhóm"

    elif [ "$INTERNATIONAL_VALID" = "1" ]; then

        SQ_SCORE="$SQ_INTERNATIONAL_SCORE"
        SQ_STATUS="$SQ_INTERNATIONAL_STATUS"
        SQ_ROUTE_LEVEL="CHƯA ĐỦ DỮ LIỆU"
        SQ_MESSAGE="Chỉ nhóm quốc tế có đủ dữ liệu; chưa thể so sánh hai nhóm"

    else

        SQ_SCORE=0
        SQ_STATUS="CHƯA ĐỦ DỮ LIỆU"
        SQ_ROUTE_LEVEL="CHƯA ĐỦ DỮ LIỆU"
        SQ_MESSAGE="Chưa đủ dữ liệu ICMP hoặc HTTPS để đánh giá chất lượng dịch vụ"

    fi
}
# LƯU CACHE
########################################################

sq_save_cache() {

    printf '%s\n' "$SQ_DOMESTIC_SCORE" > "$SQ_CACHE/diem_noi_dia"
    printf '%s\n' "$SQ_INTERNATIONAL_SCORE" > "$SQ_CACHE/diem_quoc_te"
    printf '%s\n' "$SQ_SCORE" > "$SQ_CACHE/diem_tong"

    printf '%s\n' "$SQ_DOMESTIC_AVG" > "$SQ_CACHE/do_tre_noi_dia"
    printf '%s\n' "$SQ_INTERNATIONAL_AVG" > "$SQ_CACHE/do_tre_quoc_te"

    printf '%s\n' "$SQ_DOMESTIC_JITTER" > "$SQ_CACHE/jitter_noi_dia"
    printf '%s\n' "$SQ_INTERNATIONAL_JITTER" > "$SQ_CACHE/jitter_quoc_te"

    printf '%s\n' "$SQ_DOMESTIC_LOSS" > "$SQ_CACHE/mat_goi_noi_dia"
    printf '%s\n' "$SQ_INTERNATIONAL_LOSS" > "$SQ_CACHE/mat_goi_quoc_te"

    printf '%s\n' "$SQ_LATENCY_SPREAD" > "$SQ_CACHE/do_chech_do_tre"
    printf '%s\n' "$SQ_LATENCY_SPREAD" > "$SQ_CACHE/latency_spread"

    printf '%s\n' "$SQ_DEGRADED_COUNT" > "$SQ_CACHE/so_dich_vu_suy_giam"
    printf '%s\n' "$SQ_FAILED_COUNT" > "$SQ_CACHE/so_dich_vu_loi"

    printf '%s\n' "$SQ_BEST_SERVICE" > "$SQ_CACHE/dich_vu_tot_nhat"
    printf '%s\n' "$SQ_WORST_SERVICE" > "$SQ_CACHE/dich_vu_kem_nhat"

    printf '%s\n' "$SQ_SCORE" > "$SQ_CACHE/score"
    printf '%s\n' "$SQ_STATUS" > "$SQ_CACHE/status"
    printf '%s\n' "$SQ_STATUS" > "$SQ_CACHE/trang_thai_tong"
    
    printf '%s\n' "$SQ_ROUTE_DIVERGENCE" > "$SQ_CACHE/route_divergence"
    printf '%s\n' "$SQ_ROUTE_LEVEL" > "$SQ_CACHE/route_level"
    printf '%s\n' "$SQ_ROUTE_LEVEL" > "$SQ_CACHE/muc_do_phan_hoa"

    printf '%s\n' "$SQ_MESSAGE" > "$SQ_CACHE/message"
    printf '%s\n' "$SQ_MESSAGE" > "$SQ_CACHE/thong_bao_phan_tich"
}

########################################################
# FULL SCAN
########################################################

sq_full_scan() {

    START="$(date '+%Y-%m-%d %H:%M:%S')"

    sq_reset_cache

    SQ_DEGRADED_COUNT=0
    SQ_FAILED_COUNT=0

    SQ_BEST_LAT=""
    SQ_WORST_LAT=""

    SQ_BEST_SERVICE=""
    SQ_WORST_SERVICE=""

    printf '%s\n' "$START" > "$SQ_CACHE/bat_dau"
    printf '%s\n' "FULL" > "$SQ_CACHE/che_do"

    sq_group_analyze "NOI_DIA" "$SQ_DOMESTIC_SERVICES"

    sq_group_analyze "QUOC_TE" "$SQ_INTERNATIONAL_SERVICES"

    sq_cross_analyze

    sq_save_cache

    END="$(date '+%Y-%m-%d %H:%M:%S')"

    printf '%s\n' "$END" > "$SQ_CACHE/ket_thuc"

    printf '%s\n' "$SQ_CACHE/results"
}

########################################################
# QUICK SCAN
#
# Chỉ kiểm tra một nhóm đại diện.
# Không quét toàn bộ 32 dịch vụ.
########################################################

sq_quick_scan() {

    START="$(date '+%Y-%m-%d %H:%M:%S')"

    sq_reset_cache

    SQ_DEGRADED_COUNT=0
    SQ_FAILED_COUNT=0

    SQ_BEST_LAT=""
    SQ_WORST_LAT=""

    SQ_BEST_SERVICE=""
    SQ_WORST_SERVICE=""

    printf '%s\n' "$START" > "$SQ_CACHE/bat_dau"
    printf '%s\n' "QUICK" > "$SQ_CACHE/che_do"

    QUICK_DOMESTIC='
Lazada|lazada.vn
Shopee|shopee.vn
Zalo|zalo.me
'

    QUICK_INTERNATIONAL='
Facebook|facebook.com
Cloudflare|cloudflare.com
Google|google.com
TikTok|tiktok.com
ChatGPT|chatgpt.com
'

    sq_group_analyze "NOI_DIA" "$QUICK_DOMESTIC"

    sq_group_analyze "QUOC_TE" "$QUICK_INTERNATIONAL"

    sq_cross_analyze

    sq_save_cache

    END="$(date '+%Y-%m-%d %H:%M:%S')"

    printf '%s\n' "$END" > "$SQ_CACHE/ket_thuc"

    printf '%s\n' "Service Quality Quick Scan hoàn tất"

}

########################################################
# JSON
########################################################

sq_json() {

    printf '{'

    printf '"diem_tong":%s,' \
        "$(sq_num "$SQ_SCORE")"

    printf '"trang_thai":"%s",' \
        "$(sq_json_escape "$SQ_STATUS")"

    printf '"noi_dia":{'

    printf '"diem":%s,' \
        "$(sq_num "$SQ_DOMESTIC_SCORE")"

    printf '"trang_thai":"%s",' \
        "$(sq_json_escape "$SQ_DOMESTIC_STATUS")"

    printf '"do_tre":%s,' \
        "$(sq_num "$SQ_DOMESTIC_AVG")"

    printf '"jitter":%s,' \
        "$(sq_num "$SQ_DOMESTIC_JITTER")"

    printf '"mat_goi":%s' \
        "$(sq_num "$SQ_DOMESTIC_LOSS")"

    printf '},'

    printf '"quoc_te":{'

    printf '"diem":%s,' \
        "$(sq_num "$SQ_INTERNATIONAL_SCORE")"

    printf '"trang_thai":"%s",' \
        "$(sq_json_escape "$SQ_INTERNATIONAL_STATUS")"

    printf '"do_tre":%s,' \
        "$(sq_num "$SQ_INTERNATIONAL_AVG")"

    printf '"jitter":%s,' \
        "$(sq_num "$SQ_INTERNATIONAL_JITTER")"

    printf '"mat_goi":%s' \
        "$(sq_num "$SQ_INTERNATIONAL_LOSS")"

    printf '},'

    printf '"dich_vu_tot_nhat":"%s",' \
        "$(sq_json_escape "$SQ_BEST_SERVICE")"

    printf '"dich_vu_kem_nhat":"%s",' \
        "$(sq_json_escape "$SQ_WORST_SERVICE")"

    printf '"do_chech_do_tre":%s,' \
        "$(sq_num "$SQ_LATENCY_SPREAD")"

    printf '"so_dich_vu_suy_giam":%s,' \
        "$SQ_DEGRADED_COUNT"

    printf '"so_dich_vu_loi":%s,' \
        "$SQ_FAILED_COUNT"

    printf '"phan_hoa":{'

    printf '"phat_hien":%s,' \
        "$([ "$SQ_ROUTE_DIVERGENCE" = "YES" ] && \
        echo true || echo false)"

    printf '"muc_do":"%s"' \
        "$(sq_json_escape "$SQ_ROUTE_LEVEL")"

    printf '},'

    printf '"nhan_dinh":"%s"' \
        "$(sq_json_escape "$SQ_MESSAGE")"

    printf '}'
}

########################################################
# CLI
########################################################

case "$1" in

    quick)
        sq_quick_scan
        ;;

    full)
        sq_full_scan
        ;;

    json)
        sq_json
        ;;

esac
