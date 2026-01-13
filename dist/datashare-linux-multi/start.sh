#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRODUCT_NAME="datashare"

# 检测架构
ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64) BIN="$DIR/${PRODUCT_NAME}-linux-amd64" ;;
  aarch64|arm64) BIN="$DIR/${PRODUCT_NAME}-linux-arm64" ;;
  i386|i686) BIN="$DIR/${PRODUCT_NAME}-linux-386" ;;
  *) echo "不支持的架构: $ARCH" >&2; exit 1 ;;
esac

if [ ! -x "$BIN" ]; then
  echo "二进制文件不存在或不可执行: $BIN" >&2
  exit 1
fi

# 配置目录
HOME_DIR="$DIR/config"
PIDFILE="$DIR/${PRODUCT_NAME}.pid"
LOGFILE="$DIR/${PRODUCT_NAME}.log"

mkdir -p "$HOME_DIR"

# 首次运行时创建默认配置（禁用使用报告弹框）
if [ ! -f "$HOME_DIR/config.xml" ]; then
  echo "首次运行，创建默认配置..."
  cat > "$HOME_DIR/config.xml" << 'CONFIGEOF'
<configuration version="37">
    <options>
        <listenAddress>default</listenAddress>
        <globalAnnounceEnabled>true</globalAnnounceEnabled>
        <localAnnounceEnabled>true</localAnnounceEnabled>
        <urAccepted>-1</urAccepted>
        <urSeen>3</urSeen>
        <crashReportingEnabled>false</crashReportingEnabled>
    </options>
    <gui enabled="true" tls="false" debugging="false">
        <address>0.0.0.0:8989</address>
        <apikey></apikey>
        <theme>default</theme>
    </gui>
</configuration>
CONFIGEOF
fi

# 检查是否已运行
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "${PRODUCT_NAME} 已在运行 (pid $(cat "$PIDFILE"))"
  exit 0
fi

# 后台启动（监听所有网卡，允许外部访问）
nohup "$BIN" --home="$HOME_DIR" --gui-address="0.0.0.0:8989" "$@" >"$LOGFILE" 2>&1 &
echo $! > "$PIDFILE"

# 获取本机IP
LOCAL_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "本机IP")

echo "已启动 ${PRODUCT_NAME}"
echo "  二进制: $BIN"
echo "  配置目录: $HOME_DIR"
echo "  PID: $(cat "$PIDFILE")"
echo "  日志: $LOGFILE"
echo ""
echo "访问地址:"
echo "  本地: http://127.0.0.1:8989"
echo "  外部: http://${LOCAL_IP}:8989"
