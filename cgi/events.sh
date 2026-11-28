#!/bin/sh
#
# VNPT Monitor Core
# Events CGI API
#

BASE="/overlay/vnpt-monitor"

. "$BASE/lib/events.sh"

printf "Content-Type: application/json\r\n"
printf "Cache-Control: no-cache\r\n"
printf "Pragma: no-cache\r\n"
printf "\r\n"

printf '{\n'
printf '"events":[\n'

first=1

event_list | while IFS= read -r event_line
 do
    [ -n "$event_line" ] || continue

    if [ "$first" -eq 1 ]; then
        first=0
    else
        printf ',\n'
    fi

    printf '%s' "$event_line"
done

printf '\n]\n'
printf '}\n'
