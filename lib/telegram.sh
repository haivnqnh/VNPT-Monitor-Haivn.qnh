#!/bin/sh

########################################################
# VNPT Monitor Core
# Telegram Notification Module
########################################################

. "$BASE/lib/common.sh"

########################################################
# CONFIG
########################################################

TG_ENABLE="${TG_ENABLE:-0}"
TG_BOT_TOKEN="${TG_BOT_TOKEN:-}"
TG_CHAT_ID="${TG_CHAT_ID:-}"

########################################################
# SEND
########################################################

########################################################
# TELEGRAM DISPLAY
########################################################

TG_TITLE="VNPT MONITOR Haivn.QNH"

telegram_alert_title() {
    echo "$TG_TITLE"
}

########################################################
# TEST
########################################################

telegram_test() {

    [ "$TG_ENABLE" = "1" ] || {
        echo "Telegram disabled"
        return 1
    }

    telegram_send "VNPT Monitor Core - Telegram test"

}

########################################################
# END
########################################################

telegram_send() {

    [ "$TG_ENABLE" = "1" ] || return 0

    [ -n "$TG_BOT_TOKEN" ] || return 1
    [ -n "$TG_CHAT_ID" ] || return 1

    MESSAGE="$1"

    [ -n "$MESSAGE" ] || return 1

    URL="https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage"

    curl -sS --max-time 15 \
        -X POST \
        --data-urlencode "chat_id=${TG_CHAT_ID}" \
        --data-urlencode "text=${MESSAGE}" \
        "$URL" >/dev/null 2>&1
}
