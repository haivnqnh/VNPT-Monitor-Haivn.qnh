#!/bin/sh

BASE="/overlay/vnpt-monitor"
CSV="$BASE/history/dashboard.csv"

echo "Content-Type: application/json"
echo ""

###############################################
# File not found
###############################################

if [ ! -f "$CSV" ]; then
cat <<EOF
{
  "records":0,
  "ping":[],
  "jitter":[],
  "loss":[],
  "memory":[],
  "cpu":[]
}
EOF
exit 0
fi

###############################################
# Parameters
###############################################

MODE="$(echo "$QUERY_STRING" | sed -n 's/.*mode=\([^&]*\).*/\1/p')"

LIMIT="$(echo "$QUERY_STRING" | sed -n 's/.*limit=\([0-9][0-9]*\).*/\1/p')"

[ -z "$MODE" ] && MODE="series"
[ -z "$LIMIT" ] && LIMIT=100

case "$MODE" in

################################################
# latest
################################################

latest)

awk -F',' 'NR>1{line=$0}END{

if(line==""){
    print "{}"
    exit
}

split(line,f,",")

printf("{")
printf("\"timestamp\":\"%s\",",f[1])
printf("\"epoch\":%s,",f[2])
printf("\"internet\":\"%s\",",f[3])
printf("\"wifi\":\"%s\",",f[4])
printf("\"ping\":%s,",f[5])
printf("\"jitter\":%s,",f[6])
printf("\"loss\":%s,",f[7])
printf("\"gateway\":%s,",f[8])
printf("\"tx_rate\":%s,",f[9])
printf("\"rx_rate\":%s,",f[10])
printf("\"memory\":%s,",f[11])
printf("\"cpu\":%s",f[12])
printf("}")

}' "$CSV"

;;

################################################
# stats
################################################

stats)

awk -F',' '

NR==1{next}

{

ping+=$5
jitter+=$6
loss+=$7
memory+=$11
cpu+=$12

if(c==0){

minping=maxping=$5

}else{

if($5<minping) minping=$5
if($5>maxping) maxping=$5

}

lastping=$5
lastjitter=$6
lastloss=$7
lastmemory=$11
lastcpu=$12

c++

}

END{

if(c==0){

print "{}"
exit

}

printf("{")
printf("\"records\":%d,",c)

printf("\"ping\":{")
printf("\"avg\":%.1f,",ping/c)
printf("\"min\":%.1f,",minping)
printf("\"max\":%.1f,",maxping)
printf("\"latest\":%.1f",lastping)
printf("},")

printf("\"jitter\":{")
printf("\"avg\":%.1f,",jitter/c)
printf("\"latest\":%.1f",lastjitter)
printf("},")

printf("\"loss\":{")
printf("\"avg\":%.2f,",loss/c)
printf("\"latest\":%.2f",lastloss)
printf("},")

printf("\"memory\":{")
printf("\"avg\":%.1f,",memory/c)
printf("\"latest\":%.1f",lastmemory)
printf("},")

printf("\"cpu\":{")
printf("\"avg\":%.2f,",cpu/c)
printf("\"latest\":%.2f",lastcpu)
printf("}")

printf("}")

}

' "$CSV"

;;

################################################
# series
################################################

*)

awk 'NR>1' "$CSV" | tail -n "$LIMIT" | awk -F',' '

BEGIN{

ping=""
jitter=""
loss=""
memory=""
cpu=""
count=0

}

{

epoch=$2

ping=ping sprintf("%s{\"t\":%s,\"v\":%s}",count?",":"",epoch,$5)
jitter=jitter sprintf("%s{\"t\":%s,\"v\":%s}",count?",":"",epoch,$6)
loss=loss sprintf("%s{\"t\":%s,\"v\":%s}",count?",":"",epoch,$7)
memory=memory sprintf("%s{\"t\":%s,\"v\":%s}",count?",":"",epoch,$11)
cpu=cpu sprintf("%s{\"t\":%s,\"v\":%s}",count?",":"",epoch,$12)

count++

}

END{

printf("{")
printf("\"records\":%d,",count)
printf("\"ping\":[%s],",ping)
printf("\"jitter\":[%s],",jitter)
printf("\"loss\":[%s],",loss)
printf("\"memory\":[%s],",memory)
printf("\"cpu\":[%s]",cpu)
printf("}")

}

'

;;

esac