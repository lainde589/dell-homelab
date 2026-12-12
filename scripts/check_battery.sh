#!/bin/bash
BAT_PATH="/sys/class/power_supply/BAT0"
LEVEL=$(cat "$BAT_PATH/capacity")
STATUS=$(cat "$BAT_PATH/status")

WARN_FLAG="/tmp/bat_warned"
DISCHARGE_FLAG="/tmp/bat_discharging"



if [ "$STATUS" = "Discharging" ]; then
  if [ ! -f "$DISCHARGE_FLAG" ]; then
    tg-notify "🔌 Dell server unplugged! Running on battery (${LEVEL}%)."
    touch "$DISCHARGE_FLAG"
  fi

  if [ "$LEVEL" -le 5 ]; then
    tg-notify "🚨 Dell server: ${LEVEL}% remaining! Shutting down safely."
    sleep 3
    /sbin/shutdown -h now
  elif [ "$LEVEL" -le 20 ] && [ ! -f "$WARN_FLAG" ]; then
    tg-notify "🪫 Dell server running low! ${LEVEL}% remaining - plug in charger."
    touch "$WARN_FLAG"
  fi
else
  # Notify once when switching from battery to AC power
  if [ -f "$DISCHARGE_FLAG" ]; then
    tg-notify "⚡ Dell server plugged in! Battery at ${LEVEL}% (${STATUS})."
    rm -f "$DISCHARGE_FLAG"
  fi
  rm -f "$WARN_FLAG"
fi
