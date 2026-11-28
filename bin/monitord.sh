#!/bin/sh
#
# VNPT Monitor Core
# monitord.sh
# Stable BusyBox/OpenWrt
#

BASE="/overlay/vnpt-monitor"

COLLECTOR="$BASE/bin/collector.sh"

PIDDIR="$BASE/run"
LOGDIR="$BASE/log"
CACHEDIR="$BASE/cache"

PIDFILE="$PIDDIR/monitord.pid"
LOGFILE="$LOGDIR/monitord.log"
HEARTFILE="$CACHEDIR/heartbeat"


CONFIG="$BASE/config"

[ -f "$CONFIG/monitor.conf" ] && . "$CONFIG/monitor.conf"

INTERVAL="${INTERVAL:-30}"

mkdir -p "$PIDDIR"
mkdir -p "$LOGDIR"
mkdir -p "$CACHEDIR"

log() {
    echo "$(date '+%F %T')  $*" >> "$LOGFILE"
}

cleanup() {
    rm -f "$PIDFILE"
    log "Daemon stopped."
    exit 0
}

trap cleanup INT TERM

#
# Prevent duplicate daemon
#
if [ -f "$PIDFILE" ]; then
    OLDPID="$(cat "$PIDFILE" 2>/dev/null)"

    if [ -n "$OLDPID" ] && kill -0 "$OLDPID" 2>/dev/null; then
        echo "Daemon already running ($OLDPID)"
        exit 1
    fi

    rm -f "$PIDFILE"
fi

echo $$ > "$PIDFILE"

log "===================================="
log "VNPT Monitor Daemon Started"
log "PID=$$"

while true
do
    date +%s > "$HEARTFILE"

    if [ -x "$COLLECTOR" ]; then
        "$COLLECTOR" >>"$LOGFILE" 2>&1
        RET=$?

        if [ "$RET" -ne 0 ]; then
            log "Collector exited with code $RET"
        fi
    else
        log "collector.sh not found."
    fi

    date +%s > "$HEARTFILE"

    sleep "$INTERVAL"
done