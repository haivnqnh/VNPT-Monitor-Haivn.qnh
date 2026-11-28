#!/bin/sh

BASE="/overlay/vnpt-monitor"
CACHE="$BASE/cache/service-quality"

printf 'Content-Type: application/json\r\n'
printf 'Cache-Control: no-cache, no-store, must-revalidate\r\n'
printf '\r\n'

read_cache()
{
    FILE="$CACHE/$1"

    if [ -f "$FILE" ]; then
        sed 's/\\/\\\\/g; s/"/\\"/g; :a;N;$!ba;s/\n/\\n/g' "$FILE"
    else
        printf ''
    fi
}

UPLINK=""

if [ -f "$BASE/cache/service-quality.json" ]; then
    UPLINK="$(grep -o '"uplink":"[^"]*"' \
        "$BASE/cache/service-quality.json" |
        head -1 |
        cut -d'"' -f4)"
fi

[ -z "$UPLINK" ] && UPLINK="--"

cat <<EOF
{
  "score": "$(read_cache score)",
  "status": "$(read_cache status)",
  "trang_thai_tong": "$(read_cache trang_thai_tong)",

  "domestic": {
    "score": "$(read_cache diem_noi_dia)",
    "latency": "$(read_cache do_tre_noi_dia)",
    "jitter": "$(read_cache jitter_noi_dia)",
    "loss": "$(read_cache mat_goi_noi_dia)"
  },

  "international": {
    "score": "$(read_cache diem_quoc_te)",
    "latency": "$(read_cache do_tre_quoc_te)",
    "jitter": "$(read_cache jitter_quoc_te)",
    "loss": "$(read_cache mat_goi_quoc_te)"
  },

  "best_service": "$(read_cache dich_vu_tot_nhat)",
  "worst_service": "$(read_cache dich_vu_kem_nhat)",

  "analysis": {
    "latency_spread": "$(read_cache latency_spread)",
    "route_divergence": "$(read_cache route_divergence)",
    "route_level": "$(read_cache route_level)",
    "message": "$(read_cache message)"
  },

  "services": [
EOF

FIRST=1

if [ -f "$CACHE/results" ]; then

    while IFS='|' read -r GROUP NAME LAT JITTER LOSS SCORE STATUS UPLINK ICMP_STATUS HTTPS_STATUS
    do

        [ -z "$NAME" ] && continue

        [ -z "$ICMP_STATUS" ] && ICMP_STATUS="UNKNOWN"
        [ -z "$HTTPS_STATUS" ] && HTTPS_STATUS="UNKNOWN"

        if [ "$FIRST" -eq 0 ]; then
            printf ',\n'
        fi

        FIRST=0

        cat <<EOF
    {
      "group": "$GROUP",
      "name": "$NAME",
      "latency": "$LAT",
      "jitter": "$JITTER",
      "loss": "$LOSS",
      "score": "$SCORE",
      "status": "$STATUS",
      "uplink": "$UPLINK",
      "icmp_status": "$ICMP_STATUS",
      "https_status": "$HTTPS_STATUS"
    }
EOF

    done < "$CACHE/results"

fi

cat <<EOF

  ]
}
EOF
