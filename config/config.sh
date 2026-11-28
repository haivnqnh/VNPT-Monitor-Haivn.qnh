#!/bin/sh
# VNPT Monitor Core - base configuration
BASE="/overlay/vnpt-monitor"
CONFIG="$BASE/config"
[ -f "$CONFIG/monitor.conf" ] && . "$CONFIG/monitor.conf"
