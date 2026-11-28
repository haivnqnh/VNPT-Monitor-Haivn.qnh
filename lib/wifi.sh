#!/bin/sh
#
# VNPT Monitor Core v5.1
# wifi.sh
#

########################################################
# LOAD
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# CACHE
########################################################

WIFI_IF=""
LINK_CACHE=""
INFO_CACHE=""

########################################################
# INTERFACE
########################################################

wifi_if() {

    [ -n "$WIFI_IF" ] && {
        echo "$WIFI_IF"
        return
    }

    for IF in $(iw dev 2>/dev/null | awk '$1=="Interface"{print $2}'); do
        if iw dev "$IF" link 2>/dev/null | grep -q "^Connected"; then
            WIFI_IF="$IF"
            echo "$WIFI_IF"
            return
        fi
    done

    WIFI_IF="$(iw dev 2>/dev/null | awk '$1=="Interface"{print $2; exit}')"
    echo "$WIFI_IF"
}

########################################################
# LOAD LINK
########################################################

load_link() {

    [ -n "$LINK_CACHE" ] && return

    IF="$(wifi_if)"

    [ -z "$IF" ] && return

    LINK_CACHE="$(iw dev "$IF" link 2>/dev/null)"

}

########################################################
# LOAD INFO
########################################################

load_info() {

    [ -n "$INFO_CACHE" ] && return

    IF="$(wifi_if)"

    [ -z "$IF" ] && return

    INFO_CACHE="$(iwinfo "$IF" info 2>/dev/null)"

}

########################################################
# CONNECTED
########################################################

wifi_connected() {

    load_link

    echo "$LINK_CACHE" | grep -q "^Connected"

    if [ $? -eq 0 ]
    then
        echo 1
    else
        echo 0
    fi

}

########################################################
# STATUS
########################################################

wifi_status() {

    if [ "$(wifi_connected)" = "1" ]
    then
        echo OK
    else
        echo FAIL
    fi

}

########################################################
# SSID
########################################################

wifi_ssid() {

    load_link

    echo "$LINK_CACHE" | awk -F'SSID: ' '
        /SSID:/{
            print $2
            exit
        }'

}

########################################################
# BSSID
########################################################

wifi_bssid() {

    load_link

    echo "$LINK_CACHE" | awk '
        /Connected to/{
            print $3
            exit
        }'

}

########################################################
# CHANNEL
########################################################

wifi_channel() {

    load_info

    echo "$INFO_CACHE" | awk '
        /Channel:/{

            for(i=1;i<=NF;i++){

                if($i=="Channel:"){

                    gsub("\\(","",$(i+2))

                    print $(i+1)

                    exit

                }

            }

        }'

}

########################################################
# FREQUENCY
########################################################

wifi_frequency() {

    load_link

    echo "$LINK_CACHE" | awk '
        /freq:/{

            printf "%.0f",$2

            exit

        }'

}

########################################################
# HT MODE
########################################################

wifi_ht() {

    load_info

    echo "$INFO_CACHE" | awk -F'HT Mode: ' '
        /HT Mode:/{

            print $2

            exit

        }' | awk '{print $1}'

}

########################################################
# TX RATE
########################################################

wifi_tx_rate() {

    load_link

    echo "$LINK_CACHE" | awk '
        /tx bitrate:/{

            print $3

            exit

        }'

}

########################################################
# RX RATE
########################################################

wifi_rx_rate() {

    load_link

    echo "$LINK_CACHE" | awk '
        /rx bitrate:/{

            print $3

            exit

        }'

}

########################################################
# NOISE
########################################################

wifi_noise() {

    load_info

    echo "$INFO_CACHE" | awk '
        /Noise:/{

            for(i=1;i<=NF;i++){

                if($i=="Noise:"){

                    print $(i+1)

                    exit

                }

            }

        }'

}

########################################################
# SIGNAL
########################################################

wifi_signal() {

    #
    # MT798x driver reports "unknown"
    #

    echo ""

}

########################################################
# SNR
########################################################

wifi_snr() {

    #
    # Cannot calculate without RSSI
    #

    echo ""

}

########################################################
# UPTIME
########################################################

wifi_uptime() {

    awk '{print int($1)}' /proc/uptime

}
########################################################
# JSON
########################################################

wifi_json() {

    local STATUS
    local CONNECTED
    local IFACE
    local SSID
    local BSSID
    local CHANNEL
    local FREQ
    local HT
    local TX
    local RX
    local NOISE
    local UPTIME

    STATUS="$(wifi_status)"
    CONNECTED="$(wifi_connected)"
    IFACE="$(wifi_if)"
    SSID="$(wifi_ssid)"
    BSSID="$(wifi_bssid)"
    CHANNEL="$(wifi_channel)"
    FREQ="$(wifi_frequency)"
    HT="$(wifi_ht)"
    TX="$(wifi_tx_rate)"
    RX="$(wifi_rx_rate)"
    NOISE="$(wifi_noise)"
    UPTIME="$(wifi_uptime)"

cat <<EOF
"wifi":{

"status":"$(safe_string "$STATUS")",

"connected":$(safe_number "$CONNECTED"),

"interface":"$(safe_string "$IFACE")",

"ssid":"$(safe_string "$SSID")",

"bssid":"$(safe_string "$BSSID")",

"channel":$(safe_number "$CHANNEL"),

"frequency":$(safe_number "$FREQ"),

"ht":"$(safe_string "$HT")",

"tx_rate":$(safe_number "$TX"),

"rx_rate":$(safe_number "$RX"),

"noise":$(safe_number "$NOISE"),

"signal":null,

"snr":null,

"uptime":$(safe_number "$UPTIME")

}
EOF

}

########################################################
# SELF TEST
########################################################

wifi_test() {

    wifi_json

}

########################################################
# END
########################################################
