#!/bin/sh
#
# VNPT Monitor Core v5.2
# internet.sh
#

########################################################
# LOAD
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# CONFIG
########################################################

PING_TARGET="${PING_TARGET:-1.1.1.1}"
DNS_TARGET="${DNS_TARGET:-cloudflare.com}"

########################################################
# RESULT VARIABLES
########################################################

INET_STATUS="FAIL"

PING_STATUS="FAIL"
PING_LATENCY=""
PING_JITTER=""
PING_LOSS="100"

GW_STATUS="FAIL"
GW_IP=""
GW_LATENCY=""
GW_JITTER=""
GW_LOSS="100"

DNS_STATUS="FAIL"

########################################################
# INTERNAL
########################################################

parse_latency() {

    awk '
    /min\/avg\/max/{

        split($4,a,"/")

        printf "%.0f",a[2]

    }'

}

parse_jitter() {

    awk '
    /min\/avg\/max/{

        split($4,a,"/")

        d=a[3]-a[1]

        if(d<0)d=-d

        printf "%.0f",d

    }'

}

parse_loss() {

    awk '
    /packet loss/{

        for(i=1;i<=NF;i++){

            if($i~/%/){

                gsub("%","",$i)

                print $i

                exit

            }

        }

    }'

}

########################################################
# INTERNET COLLECT
########################################################

collect_ping() {

    local RAW
    local LOSS

    RAW="$(ping -c 5 -W 1 "$PING_TARGET" 2>/dev/null)"

    PING_LATENCY="$(echo "$RAW" | parse_latency)"
    PING_JITTER="$(echo "$RAW" | parse_jitter)"
    PING_LOSS="$(echo "$RAW" | parse_loss)"

    LOSS="${PING_LOSS:-100}"

    if [ "$LOSS" -lt 100 ] 2>/dev/null
    then
        PING_STATUS="OK"
    else
        PING_STATUS="FAIL"
    fi

}

########################################################
# GATEWAY COLLECT
########################################################

collect_gateway() {

    local RAW
    local LOSS

    GW_IP="$(default_gateway)"

    RAW="$(ping -c 5 -W 1 "$GW_IP" 2>/dev/null)"

    GW_LATENCY="$(echo "$RAW" | parse_latency)"
    GW_JITTER="$(echo "$RAW" | parse_jitter)"
    GW_LOSS="$(echo "$RAW" | parse_loss)"

    LOSS="${GW_LOSS:-100}"

    if [ "$LOSS" -lt 100 ] 2>/dev/null
    then
        GW_STATUS="OK"
    else
        GW_STATUS="FAIL"
    fi

}

########################################################
# DNS COLLECT
########################################################

collect_dns() {

    if nslookup "$DNS_TARGET" >/dev/null 2>&1
    then
        DNS_STATUS="OK"
    else
        DNS_STATUS="FAIL"
    fi

}


########################################################
# MAIN COLLECT
########################################################

internet_collect() {

    collect_ping

    collect_gateway

    collect_dns


    collect_services

    if [ "$PING_STATUS" = "OK" ]
    then
        INET_STATUS="OK"
    else
        INET_STATUS="FAIL"
    fi
}
########################################################
# JSON
########################################################

internet_json() {

cat <<EOF
"internet":{

"status":"$(safe_string "$INET_STATUS")",

"ping":{
"status":"$(safe_string "$PING_STATUS")",
"latency":$(safe_number "$PING_LATENCY"),
"jitter":$(safe_number "$PING_JITTER"),
"loss":$(safe_number "$PING_LOSS")
},

"gateway":{
"status":"$(safe_string "$GW_STATUS")",
"ip":"$(safe_string "$GW_IP")",
"latency":$(safe_number "$GW_LATENCY"),
"jitter":$(safe_number "$GW_JITTER"),
"loss":$(safe_number "$GW_LOSS")
},

"dns":{
"status":"$(safe_string "$DNS_STATUS")"
},



"cloudflare":{
"status":"$(safe_string "$CLOUDFLARE_STATUS")",

"latency":$(safe_number "$CLOUDFLARE_LATENCY")
},

"google":{
"status":"$(safe_string "$GOOGLE_STATUS")",

"latency":$(safe_number "$GOOGLE_LATENCY")
},

"facebook":{
"status":"$(safe_string "$FACEBOOK_STATUS")",

"latency":$(safe_number "$FACEBOOK_LATENCY")
},

"tiktok":{
"status":"$(safe_string "$TIKTOK_STATUS")",

"latency":$(safe_number "$TIKTOK_LATENCY")
}

}
EOF

}

########################################################
# SELF TEST
########################################################

internet_test() {

    internet_collect

    internet_json

}

########################################################
# END
########################################################
########################################################
# SERVICE PROBE
########################################################



########################################################
# SERVICE PING
########################################################

probe_ping_service() {

    local TARGET="$1"
    local RESULT
    local AVG

    RESULT="$(ping -4 -c 4 -W 2 "$TARGET" 2>/dev/null)"

    AVG="$(echo "$RESULT" |
        awk -F'/' '/round-trip/ {
            printf "%.1f", $4
        }')"

    if [ -n "$AVG" ]
    then
        SERVICE_PING_STATUS="OK"
        SERVICE_PING_LATENCY="$AVG"
    else
        SERVICE_PING_STATUS="FAIL"
        SERVICE_PING_LATENCY=""
    fi
}

########################################################
# COLLECT SERVICES
########################################################

collect_services() {

    CLOUDFLARE_STATUS="FAIL"
    CLOUDFLARE_LATENCY=""

    GOOGLE_STATUS="FAIL"
    GOOGLE_LATENCY=""

    FACEBOOK_STATUS="FAIL"
    FACEBOOK_LATENCY=""

    TIKTOK_STATUS="FAIL"
    TIKTOK_LATENCY=""

    probe_ping_service "1.1.1.1"
    CLOUDFLARE_STATUS="$SERVICE_PING_STATUS"
    CLOUDFLARE_LATENCY="$SERVICE_PING_LATENCY"

    probe_ping_service "www.google.com"
    GOOGLE_STATUS="$SERVICE_PING_STATUS"
    GOOGLE_LATENCY="$SERVICE_PING_LATENCY"

    probe_ping_service "www.facebook.com"
    FACEBOOK_STATUS="$SERVICE_PING_STATUS"
    FACEBOOK_LATENCY="$SERVICE_PING_LATENCY"

    probe_ping_service "www.tiktok.com"
    TIKTOK_STATUS="$SERVICE_PING_STATUS"
    TIKTOK_LATENCY="$SERVICE_PING_LATENCY"
}




