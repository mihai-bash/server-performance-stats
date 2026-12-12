#!/usr/bin/env bash

set -uo pipefail

cpu_usage() {
    local user nice system idle iowait irq softirq steal
    local idle1 total1 idle2 total2

    read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
    idle1=$((idle + iowait))
    total1=$((user + nice + system + idle + iowait + irq + softirq + steal))

    sleep 1

    read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
    idle2=$((idle + iowait))
    total2=$((user + nice + system + idle + iowait + irq + softirq + steal))

    # Share of the elapsed time that the CPU was busy
    awk -v di=$((idle2 - idle1)) -v dt=$((total2 - total1)) \
        'BEGIN {printf "CPU usage: %.1f%%\n", (dt - di) / dt * 100}'
}

disk_usage() {
    df -P -k | awk '
        NR > 1 && $1 ~ /^\/dev\// && $1 !~ /^\/dev\/loop/ && !seen[$1]++ {
            size += $2
            used += $3
            avail += $4
        }
        END {
            if (size == 0) {print "Disk usage: no disks found"; exit 1 }
            gb = 1024 * 1024
            printf "Disk usage: %.1f GB used / %.1f GB total (%.1f%%)\n", used / gb, size / gb, used / (used + avail) * 100
            printf "Disk free:  %.1f GB (%.1f%%)\n", avail / gb, avail / (used + avail) * 100
        }'
}

top_cpu() {
    echo "Top 5 processes by CPU:"
    ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 6
}

top_mem() {
    echo "Top 5 processes by memory usage:"
    ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -n 6
}

cpu_usage
disk_usage
top_cpu
top_mem