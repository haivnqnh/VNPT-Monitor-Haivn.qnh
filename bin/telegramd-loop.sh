#!/bin/sh

########################################################
# VNPT Monitor Core
# Telegram Command Listener Loop
# Development: v5.1.3
########################################################

BASE="/overlay/vnpt-monitor"
TELEGRAMD="$BASE/bin/telegramd.sh"

while true
do
    if [ -x "$TELEGRAMD" ]; then
        "$TELEGRAMD"
        RET=$?

        case "$RET" in
            0)
                sleep 1
                ;;
            *)
                sleep 5
                ;;
        esac
    else
        sleep 10
    fi
done
