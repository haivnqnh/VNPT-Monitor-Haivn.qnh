#!/bin/sh
#
# VNPT Monitor Core v5.2
# system.sh
#

########################################################
# LOAD
########################################################

. /overlay/vnpt-monitor/lib/common.sh

########################################################
# RESULT VARIABLES
########################################################

SYS_HOSTNAME=""
SYS_KERNEL=""
SYS_UPTIME=0

CPU_CORES=0
CPU_LOAD1=0
CPU_LOAD5=0
CPU_LOAD15=0

MEM_TOTAL=0
MEM_FREE=0
MEM_USED=0
MEM_USAGE=0

########################################################
# HOSTNAME
########################################################

collect_hostname() {

    SYS_HOSTNAME="$(cat /proc/sys/kernel/hostname 2>/dev/null)"

}

########################################################
# KERNEL
########################################################

collect_kernel() {

    SYS_KERNEL="$(uname -r 2>/dev/null)"

}

########################################################
# UPTIME
########################################################

collect_uptime() {

    SYS_UPTIME="$(awk '{print int($1)}' /proc/uptime 2>/dev/null)"

}

########################################################
# CPU
########################################################

collect_cpu() {

    CPU_CORES="$(grep -c '^processor' /proc/cpuinfo 2>/dev/null)"

    read CPU_LOAD1 CPU_LOAD5 CPU_LOAD15 _ </proc/loadavg

    [ -z "$CPU_CORES" ] && CPU_CORES=1

    [ -z "$CPU_LOAD1" ] && CPU_LOAD1=0
    [ -z "$CPU_LOAD5" ] && CPU_LOAD5=0
    [ -z "$CPU_LOAD15" ] && CPU_LOAD15=0

}

########################################################
# MEMORY
########################################################

collect_memory() {

    MEM_TOTAL=$(awk '/MemTotal/ {print int($2/1024); exit}' /proc/meminfo)

    MEM_FREE=$(awk '/MemAvailable/ {print int($2/1024); exit}' /proc/meminfo)

    if [ -z "$MEM_FREE" ]
    then
        MEM_FREE=$(awk '/MemFree/ {print int($2/1024); exit}' /proc/meminfo)
    fi

    [ -z "$MEM_TOTAL" ] && MEM_TOTAL=0
    [ -z "$MEM_FREE" ] && MEM_FREE=0

    MEM_USED=$((MEM_TOTAL - MEM_FREE))

    if [ "$MEM_TOTAL" -gt 0 ]
    then
        MEM_USAGE=$((MEM_USED * 100 / MEM_TOTAL))
    else
        MEM_USAGE=0
    fi

}
########################################################
# COLLECT
########################################################

system_collect() {

    collect_hostname

    collect_kernel

    collect_uptime

    collect_cpu

    collect_memory

}
########################################################
# JSON
########################################################

system_json() {

cat <<EOF
"system":{

"hostname":"$(safe_string "$SYS_HOSTNAME")",

"kernel":"$(safe_string "$SYS_KERNEL")",

"uptime":$(safe_number "$SYS_UPTIME"),

"cpu":{

"cores":$(safe_number "$CPU_CORES"),

"load1":$(safe_number "$CPU_LOAD1"),

"load5":$(safe_number "$CPU_LOAD5"),

"load15":$(safe_number "$CPU_LOAD15")

},

"memory":{

"total":$(safe_number "$MEM_TOTAL"),

"used":$(safe_number "$MEM_USED"),

"free":$(safe_number "$MEM_FREE"),

"usage":$(safe_number "$MEM_USAGE")

}

}
EOF

}

########################################################
# SELF TEST
########################################################

system_test() {

    system_collect

    system_json

}

########################################################
# END
########################################################