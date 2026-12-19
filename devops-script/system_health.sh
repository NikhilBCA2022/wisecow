#!/bin/bash

echo "===== SYSTEM HEALTH MONITOR ====="

# 1. Check CPU Usage
CPU=$(vmstat 1 2 | tail -1 | awk '{print 100-$15}')

echo "CPU Usage: $CPU%"

if (( $(echo "$CPU > 80" | bc -l) )); then
    echo "ALERT: High CPU Usage!"
fi

# 2. Check Memory Usage
MEMORY=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')

echo "Memory Usage: $MEMORY%"

if [ "$MEMORY" -gt 80 ]; then
    echo "ALERT: High Memory Usage!"
fi

# 3. Check Disk Usage
DISK=$(df / | awk 'NR==2 {print $5}' | tr -d '%')

echo "Disk Usage: $DISK%"

if [ "$DISK" -gt 80 ]; then
    echo "ALERT: Disk Space is Running Low!"
fi

# 4. Check Running Processes
PROCESS=$(ps -e --no-headers | wc -l)

echo "Running Processes: $PROCESS"

if [ "$PROCESS" -gt 300 ]; then
    echo "ALERT: Too Many Running Processes!"
fi

echo "===== MONITORING COMPLETED ====="

