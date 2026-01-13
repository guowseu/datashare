#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRODUCT_NAME="datashare"
PIDFILE="$DIR/${PRODUCT_NAME}.pid"

if [ ! -f "$PIDFILE" ]; then
  echo "${PRODUCT_NAME} 未运行"
  exit 1
fi

PID=$(cat "$PIDFILE")

if kill -0 "$PID" 2>/dev/null; then
  LOCAL_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "本机IP")
  echo "${PRODUCT_NAME} 正在运行 (pid $PID)"
  echo "Web界面:"
  echo "  本地: http://127.0.0.1:8989"
  echo "  外部: http://${LOCAL_IP}:8989"
  exit 0
else
  echo "${PRODUCT_NAME} 未运行 (进程已退出)"
  rm -f "$PIDFILE"
  exit 1
fi
