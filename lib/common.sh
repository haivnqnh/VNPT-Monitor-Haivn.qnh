#!/bin/sh
#
# VNPT Monitor Core v5.1
# common.sh
#

export LC_ALL=C

########################################################
# VERSION
########################################################

VERSION="5.1"

########################################################
# PATH
########################################################

BASE="/overlay/vnpt-monitor"

BIN="$BASE/bin"
LIB="$BASE/lib"
CACHE="$BASE/cache"
CONFIG="$BASE/config"
TMP="$BASE/tmp"
HISTORY="$BASE/history"
REPORT="$BASE/report"
PLUGIN="$BASE/plugins"

DASHBOARD_JSON="$CACHE/dashboard.json"

########################################################
# LOAD CONFIG
########################################################

[ -f "$CONFIG/config.sh" ] && . "$CONFIG/config.sh"

[ -f "$CONFIG/monitor.conf" ] && . "$CONFIG/monitor.conf"

########################################################
# INIT
########################################################

mkdir -p "$CACHE"
mkdir -p "$TMP"
mkdir -p "$HISTORY"
mkdir -p "$REPORT"

touch "$DASHBOARD_JSON"

########################################################
# TIME
########################################################

timestamp() {
    date "+%F %T"
}

epoch() {
    date "+%s"
}

########################################################
# LOG
########################################################

log_info() {
    logger -t "VNPT-Monitor" "$*"
}

log_warn() {
    logger -p daemon.warning -t "VNPT-Monitor" "$*"
}

log_error() {
    logger -p daemon.err -t "VNPT-Monitor" "$*"
}

########################################################
# STRING
########################################################

trim() {
    echo "$1" | sed 's/^ *//;s/ *$//'
}

########################################################
# NUMBER
########################################################

is_number() {

    echo "$1" | grep -Eq '^-?[0-9]+(\.[0-9]+)?$'

}

########################################################
# JSON SAFE
########################################################

safe_string() {

    local V="$1"

    [ -z "$V" ] && {
        printf ""
        return
    }

    printf "%s" "$V" | sed 's/"/\\"/g'

}

safe_number() {

    local V="$1"

    if is_number "$V"
    then
        printf "%s" "$V"
    else
        printf "0"
    fi

}

########################################################
# STATUS
########################################################

status_ok() {
    printf "OK"
}

status_fail() {
    printf "FAIL"
}

status_unknown() {
    printf "UNKNOWN"
}

########################################################
# FILE
########################################################

ensure_dir() {

    [ -d "$1" ] || mkdir -p "$1"

}

ensure_file() {

    [ -f "$1" ] || touch "$1"

}

########################################################
# JSON HELPERS
########################################################

json_begin() {
    printf "{\n"
}

json_end() {
    printf "}\n"
}

json_string() {

    printf "\"%s\":\"%s\"" \
        "$1" \
        "$(safe_string "$2")"

}

json_number() {

    printf "\"%s\":%s" \
        "$1" \
        "$(safe_number "$2")"

}

########################################################
# NETWORK
########################################################

default_gateway() {

    ip route | awk '/default/ {print $3; exit}'

}

########################################################
# VALIDATION
########################################################

json_validate() {

    command -v jsonfilter >/dev/null 2>&1 || return 0

    jsonfilter < "$1" >/dev/null 2>&1

}

########################################################
# END
########################################################