#!/bin/bash

# Handle only login and logout events
case "$PAM_TYPE" in
  open_session|close_session) ;;
  *) exit 0 ;;
esac

export PATH="$PATH:/usr/sbin:/sbin"

HOST=$(hostname)
DATE=$(date "+%Y-%m-%d %H:%M:%S")
IP="${PAM_RHOST:-local}"

(
  sleep 2

  # 1. Auto-detect client hostname (Router DNS -> mDNS)
  DEV_NAME=$(getent hosts "$IP" 2>/dev/null | awk '{print $2}' | head -n 1)
  if [ -z "$DEV_NAME" ] && command -v avahi-resolve >/dev/null 2>&1; then
    DEV_NAME=$(avahi-resolve -a "$IP" 2>/dev/null | awk '{print $2}')
  fi
  DEV_NAME="${DEV_NAME:-Unresolved}"

  # 2. Extract MAC address from ARP table (if available)
  MAC=$(ip neigh show "$IP" 2>/dev/null | awk '{print $5}' | head -n 1)
  MAC_LINE=""
  [ -n "$MAC" ] && MAC_LINE=$'\n'"🔌 MAC: ${MAC}"

  # 3. Detect network type
  case "$IP" in
    192.168.*) NET="LAN" ;;
    10.*|172.1[6-9].*|172.2[0-9].*|172.3[0-1].*) NET="VPN / Private" ;;
    local|127.*) NET="Localhost" ;;
    *) NET="🌍 External" ;;
  esac

  # 4. Count active SSH TCP sessions and build kill hints
  SESSIONS=$(ss -Htn state established '( sport = :22 )' | wc -l)
  SESSION_HINT=""

  if { [ "$PAM_TYPE" = "open_session" ] && [ "$SESSIONS" -gt 1 ]; } || \
     { [ "$PAM_TYPE" = "close_session" ] && [ "$SESSIONS" -gt 0 ]; }; then
    LIST=$(ss -Htnp state established '( sport = :22 )' 2>/dev/null | while read -r _ _ _ peer proc; do
      p_ip="${peer%:*}"
      p_pid=$(echo "$proc" | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
      if [ -n "$p_pid" ]; then
        echo "• ${p_ip} -> sudo kill ${p_pid}"
      else
        echo "• ${p_ip}"
      fi
    done)
    SESSION_HINT=$'\n\n'"⚠️ Other active sessions:"$'\n'"${LIST}"
  fi

  if [ "$PAM_TYPE" = "open_session" ]; then
    MSG="🔐 SSH Login on ${HOST}

💻 Hostname: ${DEV_NAME}
👤 User: ${PAM_USER}
🌐 From: ${IP} (${NET})${MAC_LINE}
📊 Active sessions: ${SESSIONS}
🕒 Time: ${DATE}${SESSION_HINT}"
  else
    MSG="🔓 SSH Logout on ${HOST}

💻 Hostname: ${DEV_NAME}
👤 User: ${PAM_USER}
🌐 From: ${IP} (${NET})
📊 Active sessions: ${SESSIONS}
🕒 Time: ${DATE}${SESSION_HINT}"
  fi

  tg-notify "$MSG"
) >/dev/null 2>&1 &
