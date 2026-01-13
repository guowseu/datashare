#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRODUCT_NAME="datashare"
PIDFILE="$DIR/${PRODUCT_NAME}.pid"

if [ ! -f "$PIDFILE" ]; then
  echo "${PRODUCT_NAME} 未在运行 (PID文件不存在)"
  exit 0
fi

PID=$(cat "$PIDFILE")

if ! kill -0 "$PID" 2>/dev/null; then
  echo "${PRODUCT_NAME} 未在运行 (进程不存在)"
  rm -f "$PIDFILE"
  exit 0
fi

echo "正在停止 ${PRODUCT_NAME} (pid $PID)..."
kill "$PID"

# 等待进程退出
for i in {1..30}; do
  if ! kill -0 "$PID" 2>/dev/null; then
    rm -f "$PIDFILE"
    echo "${PRODUCT_NAME} 已停止"
    exit 0
  fi
  sleep 1
done

echo "进程未能正常退出，强制终止..."
kill -9 "$PID" 2>/dev/null || true
rm -f "$PIDFILE"
echo "${PRODUCT_NAME} 已强制停止"
