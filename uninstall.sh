#!/bin/sh
set -eu
BASE="/overlay/vnpt-monitor"
[ "$(id -u)" = "0" ] || { echo "Run as root." >&2; exit 1; }

for service in vnpt-monitor vnpt-telegramd; do
    if [ -x "/etc/init.d/$service" ]; then
        "/etc/init.d/$service" stop || true
        "/etc/init.d/$service" disable || true
        rm -f "/etc/init.d/$service"
    fi
done

[ -L /www/vnpt-monitor ] && [ "$(readlink /www/vnpt-monitor)" = "$BASE/web" ] && rm -f /www/vnpt-monitor
for name in dashboard.sh health.sh history.sh service-quality.sh events.sh; do
    path="/www/cgi-bin/$name"
    if [ -L "$path" ] && [ "$(readlink "$path")" = "$BASE/cgi/$name" ]; then
        rm -f "$path"
    fi
done

# Deliberately preserve configs, cache, history, logs, reports and the code tree.
echo "Services and package symlinks removed. Preserved $BASE and all user data."
echo "After backing up what you need, remove $BASE manually if a full cleanup is desired."
