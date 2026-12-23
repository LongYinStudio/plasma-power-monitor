#!/bin/sh
# Fast, dependency-light system power & memory reader for Plasma Power Monitor.
# Outputs key=value lines parsed by QML.

ts=$(date +%s%N)

rapl_core=""
rapl_core_max=""
rapl_pkg=""
rapl_pkg_max=""
rapl_gpu=""
rapl_gpu_max=""
rapl_psys=""
rapl_psys_max=""

for d in /sys/class/powercap/intel-rapl:* /sys/class/powercap/amd-rapl:*; do
    [ -r "$d/energy_uj" ] && [ -r "$d/name" ] || continue
    read -r name < "$d/name" 2>/dev/null || continue
    read -r val < "$d/energy_uj" 2>/dev/null || continue
    max=""
    [ -r "$d/max_energy_range_uj" ] && read -r max < "$d/max_energy_range_uj" 2>/dev/null

    case "$name" in
        core)
            if [ -z "$rapl_core" ]; then
                rapl_core="$val"
                rapl_core_max="$max"
            fi
            ;;
        package-0)
            if [ -z "$rapl_pkg" ]; then
                rapl_pkg="$val"
                rapl_pkg_max="$max"
            fi
            ;;
        uncore)
            if [ -z "$rapl_gpu" ]; then
                rapl_gpu="$val"
                rapl_gpu_max="$max"
            fi
            ;;
        psys)
            if [ -z "$rapl_psys" ]; then
                rapl_psys="$val"
                rapl_psys_max="$max"
            fi
            ;;
    esac
done

gpu_hwmon_uw=""
for card in /sys/class/drm/card*/device/hwmon/hwmon*; do
    [ -d "$card" ] || continue
    if [ -r "$card/power1_average" ]; then
        read -r gpu_hwmon_uw < "$card/power1_average" 2>/dev/null
        break
    elif [ -r "$card/power1_input" ]; then
        read -r gpu_hwmon_uw < "$card/power1_input" 2>/dev/null
        break
    fi
done

bat_cap=""
bat_status=""
bat_power_uw=""
for b in /sys/class/power_supply/BAT*; do
    [ -d "$b" ] || continue
    [ -r "$b/capacity" ] && read -r bat_cap < "$b/capacity" 2>/dev/null
    [ -r "$b/status" ] && read -r bat_status < "$b/status" 2>/dev/null
    if [ -r "$b/power_now" ]; then
        read -r bat_power_uw < "$b/power_now" 2>/dev/null
    elif [ -r "$b/current_now" ] && [ -r "$b/voltage_now" ]; then
        read -r cur < "$b/current_now" 2>/dev/null
        read -r vol < "$b/voltage_now" 2>/dev/null
        if [ -n "$cur" ] && [ -n "$vol" ]; then
            bat_power_uw=$(awk -v c="$cur" -v v="$vol" 'BEGIN { if (c < 0) c = -c; printf "%.0f", (c * v) / 1000000 }')
        fi
    fi
    break
done

ac_online=""
for ac in /sys/class/power_supply/AC* /sys/class/power_supply/ADP*; do
    [ -r "$ac/online" ] || continue
    read -r ac_online < "$ac/online" 2>/dev/null
    break
done

mem_line=$(awk '/^MemTotal:/ { t=$2 } /^MemAvailable:/ { a=$2 } END { printf "%s %s", t, a }' /proc/meminfo)

printf "ts=%s\ncore=%s:%s\npkg=%s:%s\ngpu=%s:%s\ngpu_uw=%s\npsys=%s:%s\nbat_cap=%s\nbat_status=%s\nbat_uw=%s\nac_online=%s\nmem=%s\n" \
    "$ts" \
    "$rapl_core" "$rapl_core_max" \
    "$rapl_pkg" "$rapl_pkg_max" \
    "$rapl_gpu" "$rapl_gpu_max" \
    "$gpu_hwmon_uw" \
    "$rapl_psys" "$rapl_psys_max" \
    "$bat_cap" "$bat_status" "$bat_power_uw" "$ac_online" \
    "$mem_line"
