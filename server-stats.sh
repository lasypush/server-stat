#!/bin/bash

# ==========================
# SIMPLE TERMINAL MONITOR UI
# ==========================

# ---------- COLORS ----------
RED=$(tput setaf 1)
GREEN=$(tput setaf 2)
YELLOW=$(tput setaf 3)
CYAN=$(tput setaf 6)
BOLD=$(tput bold)
RESET=$(tput sgr0)

# ---------- UI HELPERS ----------
draw_line() {
  printf "%*s\n" "$(tput cols)" "" | tr ' ' '-'
}

progress_bar() {
  local percent=$1
  local width=30
  local filled=$((percent * width / 100))
  local empty=$((width - filled))

  printf "["
  printf "%0.s#" $(seq 1 $filled)
  printf "%0.s " $(seq 1 $empty)
  printf "] %s%%\n" "$percent"
}

# ---------- METRICS ----------

get_cpu_usage_value() {
  read cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

  total=$((user + nice + system + idle + iowait + irq + softirq + steal))
  idle_total=$((idle + iowait))

  total_diff=$((total - prev_total))
  idle_diff=$((idle_total - prev_idle))

  cpu_usage=$((100 * (total_diff - idle_diff) / total_diff))

  prev_total=$total
  prev_idle=$idle_total

  echo "$cpu_usage"
}

get_memory_usage_value() {
  awk '
    /MemTotal/ {total=$2}
    /MemAvailable/ {avail=$2}
    END {print int((total-avail)*100/total)}
  ' /proc/meminfo
}

get_total_disk_usage_value() {
  df -P --total | awk '/total/ {gsub("%",""); print $5}'
}

get_top_cpu_processes() {
  ps -eo pid,comm,%cpu --sort=-%cpu | head -n 6
}

get_top_mem_processes() {
  ps -eo pid,comm,%mem --sort=-%mem | head -n 6
}

# ---------- UI ----------
draw_ui() {
  clear

  echo "${BOLD}${CYAN}SYSTEM MONITOR${RESET}"
  draw_line

  cpu=$(get_cpu_usage_value)
  mem=$(get_memory_usage_value)
  disk=$(get_total_disk_usage_value)

  echo "${BOLD}CPU Usage:${RESET}"
  progress_bar "$cpu"

  echo "${BOLD}Memory Usage:${RESET}"
  progress_bar "$mem"

  echo "${BOLD}Disk Usage:${RESET}"
  progress_bar "$disk"

  draw_line

  echo "${BOLD}Top CPU Processes:${RESET}"
  get_top_cpu_processes
  echo

  echo "${BOLD}Top Memory Processes:${RESET}"
  get_top_mem_processes

  draw_line
  echo "Refresh: 2s | Press Ctrl+C to exit"
}

# ---------- INIT ----------
prev_total=0
prev_idle=0

# First read to initialize deltas
get_cpu_usage_value > /dev/null

# ---------- MAIN LOOP ----------
while true; do
  draw_ui
  sleep 2
done
