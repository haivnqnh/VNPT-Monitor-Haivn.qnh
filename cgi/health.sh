#!/bin/sh

########################################################
# LOAD
########################################################

BASE="/overlay/vnpt-monitor"

. "$BASE/lib/common.sh"
. "$BASE/lib/internet.sh"
. "$BASE/lib/wifi.sh"
. "$BASE/lib/system.sh"
. "$BASE/lib/health.sh"

PIDFILE="$BASE/run/monitord.pid"
HEARTFILE="$BASE/cache/heartbeat"
CSVFILE="$BASE/history/dashboard.csv"
CACHEFILE="$BASE/cache/dashboard.json"

########################################################
# COLLECT
########################################################

internet_collect
WIFI_STATUS="$(wifi_status)"
system_collect
health_collect

########################################################
# LEGACY METRICS
########################################################

now=$(epoch)
timestr=$(timestamp)

status="STOPPED"
pid=""
collector="STOPPED"
dashboard_age=-1
heartbeat_age=-1
rows=0
size=0

if [ -f "$PIDFILE" ]; then
    pid=$(cat "$PIDFILE" 2>/dev/null)

    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        status="RUNNING"
    else
        pid=""
    fi
fi

collector="$status"

if [ -f "$CACHEFILE" ]; then
    cache_time=$(date -r "$CACHEFILE" +%s 2>/dev/null)

    case "$cache_time" in
        ''|*[!0-9]*)
            dashboard_age=-1
        ;;
        *)
            dashboard_age=$((now - cache_time))
        ;;
    esac
fi

if [ -f "$HEARTFILE" ]; then
    heartbeat_time=$(cat "$HEARTFILE" 2>/dev/null)

    case "$heartbeat_time" in
        ''|*[!0-9]*)
            heartbeat_age=-1
        ;;
        *)
            heartbeat_age=$((now - heartbeat_time))
        ;;
    esac
fi

if [ -f "$CSVFILE" ]; then
    rows=$(wc -l < "$CSVFILE" 2>/dev/null)
    size=$(wc -c < "$CSVFILE" 2>/dev/null)
fi

########################################################
# CGI HEADER
########################################################

printf "Content-Type: application/json\r\n"
printf "Cache-Control: no-cache\r\n"
printf "Pragma: no-cache\r\n"
printf "\r\n"

########################################################
# JSON
########################################################

printf '{\n'
printf '  "timestamp":"%s",\n' "$(safe_string "$timestr")"
printf '  "epoch":%s,\n' "$(safe_number "$now")"
printf '  "collector":"%s",\n' "$(safe_string "$collector")"
printf '  "dashboard_age":%s,\n' "$(safe_number "$dashboard_age")"
printf '  "daemon":{\n'
printf '    "status":"%s",\n' "$(safe_string "$status")"
printf '    "pid":"%s",\n' "$(safe_string "$pid")"
printf '    "heartbeat_age":%s\n' "$(safe_number "$heartbeat_age")"
printf '  },\n'
printf '  "history":{\n'
printf '    "rows":%s,\n' "$(safe_number "$rows")"
printf '    "size":%s\n' "$(safe_number "$size")"
printf '  },\n'
printf '  "health":{\n'
printf '    "status":"%s",\n' "$(safe_string "$HEALTH_STATUS")"
printf '    "message":"%s"\n' "$(safe_string "$HEALTH_MESSAGE")"
printf '  }\n'
printf '}\n'

########################################################
# END
########################################################

exit 0
