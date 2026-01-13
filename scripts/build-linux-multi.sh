#!/usr/bin/env bash
#
# DataShare Linux 多架构打包脚本
# 生成包含多个架构的单一发行包，可自动检测并运行正确的二进制文件
#
# 使用方法: ./scripts/build-linux-multi.sh
#

set -euo pipefail

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 项目配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_ROOT"

# 产品名称
PRODUCT_NAME="datashare"
VERSION=${1:-$(go run build.go version)}
OUTPUT_DIR="$PROJECT_ROOT/dist"
PACKAGE_DIR="$OUTPUT_DIR/${PRODUCT_NAME}-linux-multi"

# 要构建的 Linux 架构
LINUX_ARCHS=(
    "amd64"
    "arm64"
    "386"
)

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}  ${PRODUCT_NAME} Linux 多架构打包工具${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${GREEN}版本:${NC} $VERSION"
echo -e "${GREEN}输出目录:${NC} $PACKAGE_DIR"
echo ""

# 创建输出目录
mkdir -p "$PACKAGE_DIR"
rm -rf "$PACKAGE_DIR"/*

# 构建每个架构
echo -e "${YELLOW}开始构建...${NC}"
for ARCH in "${LINUX_ARCHS[@]}"; do
    echo -e "${BLUE}构建:${NC} linux/$ARCH"
    
    # 构建二进制文件
    go run build.go -goos linux -goarch "$ARCH" build
    
    # 构建后的二进制文件名
    # 跨平台编译输出到项目根目录，本地编译输出到 bin/
    if [ -f "$PROJECT_ROOT/syncthing" ]; then
        BUILD_OUTPUT="$PROJECT_ROOT/syncthing"
    elif [ -f "$PROJECT_ROOT/bin/syncthing" ]; then
        BUILD_OUTPUT="$PROJECT_ROOT/bin/syncthing"
    else
        echo -e "${RED}错误: 找不到构建输出文件${NC}"
        exit 1
    fi
    
    # 移动并重命名二进制文件到包目录
    mv "$BUILD_OUTPUT" "$PACKAGE_DIR/${PRODUCT_NAME}-linux-${ARCH}"
    chmod +x "$PACKAGE_DIR/${PRODUCT_NAME}-linux-${ARCH}"
    
    echo -e "${GREEN}✓${NC} linux/$ARCH 完成"
done

# 创建启动脚本
echo -e "${YELLOW}创建启动脚本...${NC}"

cat > "$PACKAGE_DIR/start.sh" << 'STARTSCRIPT'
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
STARTSCRIPT

# 创建停止脚本
cat > "$PACKAGE_DIR/stop.sh" << 'STOPSCRIPT'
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
STOPSCRIPT

# 创建状态脚本
cat > "$PACKAGE_DIR/status.sh" << 'STATUSSCRIPT'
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
STATUSSCRIPT

# 创建 README
cat > "$PACKAGE_DIR/README.md" << 'README'
# DataShare - 企业级文件同步服务

本包包含适用于多种 Linux 架构的 DataShare 可执行文件，可自动检测系统架构并运行对应版本。

## 📋 支持的架构

| 架构 | 文件名 | 适用场景 |
|------|--------|----------|
| x86_64 (amd64) | datashare-linux-amd64 | 大多数桌面和服务器 |
| ARM64 (aarch64) | datashare-linux-arm64 | 树莓派4、ARM服务器、Apple Silicon Linux VM |
| i386 (x86) | datashare-linux-386 | 旧版32位系统 |

## 🚀 快速开始

### 1. 解压安装包
```bash
tar -xzf datashare-linux-multi.tar.gz
cd datashare-linux-multi
```

### 2. 启动服务
```bash
./start.sh
```

### 3. 访问 Web 管理界面
打开浏览器访问:
- **本地访问**: http://127.0.0.1:8989
- **外部访问**: http://服务器IP:8989

首次访问需要设置管理员账号密码。

> ⚠️ 注意: 服务默认监听 0.0.0.0:8989，允许外部访问。请确保设置强密码并配置防火墙。

## 📖 使用说明

### 启动服务
```bash
./start.sh
```
- 自动检测系统架构
- 后台运行，日志输出到 datashare.log
- 配置文件保存在 config/ 目录

### 停止服务
```bash
./stop.sh
```

### 查看运行状态
```bash
./status.sh
```

### 前台运行（调试模式）
```bash
# 自动选择架构
ARCH=$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/;s/i.86/386/')
./datashare-linux-$ARCH

# 或指定架构
./datashare-linux-amd64 --help
```

### 查看日志
```bash
# 实时查看日志
tail -f datashare.log

# 查看最近100行
tail -100 datashare.log
```

## 📁 目录结构

```
datashare-linux-multi/
├── datashare-linux-amd64    # x86_64 可执行文件
├── datashare-linux-arm64    # ARM64 可执行文件
├── datashare-linux-386      # i386 可执行文件
├── start.sh                 # 启动脚本
├── stop.sh                  # 停止脚本
├── status.sh                # 状态查看脚本
├── README.md                # 本说明文件
├── config/                  # 配置目录（首次运行后创建）
│   ├── config.xml           # 主配置文件
│   ├── cert.pem             # TLS证书
│   ├── key.pem              # TLS私钥
│   └── index-v0.14.0.db/    # 数据库
├── datashare.log            # 运行日志
└── datashare.pid            # 进程ID文件
```

## ⚙️ 常用配置

### 修改监听端口
默认监听地址为 `0.0.0.0:8989`（允许外部访问）。

如需修改，编辑 `config/config.xml`，找到 `<gui>` 部分：
```xml
<gui enabled="true" tls="false" debugging="false">
    <address>0.0.0.0:8989</address>  <!-- 修改端口或改为127.0.0.1仅本地访问 -->
</gui>
```

或在 start.sh 中修改启动参数：
```bash
--gui-address="0.0.0.0:8989"  # 修改为所需端口
```

### 设置开机自启（systemd）
创建 `/etc/systemd/system/datashare.service`：
```ini
[Unit]
Description=DataShare File Synchronization
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/datashare-linux-multi
ExecStart=/opt/datashare-linux-multi/datashare-linux-amd64 --home=/opt/datashare-linux-multi/config
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

然后启用服务：
```bash
systemctl daemon-reload
systemctl enable datashare
systemctl start datashare
```

## 🔒 安全建议

1. **设置强密码** - 首次访问时务必设置复杂的管理员密码
2. **启用 HTTPS** - 生产环境建议启用 TLS 加密
3. **防火墙配置** - 仅开放必要端口（默认 8989 和 22000）
4. **定期备份** - 备份 config/ 目录

## 🆘 故障排除

### 启动失败
```bash
# 查看详细日志
tail -100 datashare.log

# 前台运行查看错误
./datashare-linux-amd64 --home=./config
```

### 端口被占用
```bash
# 检查端口占用
netstat -tlnp | grep 8989
lsof -i :8989
```

### 权限问题
```bash
# 确保执行权限
chmod +x *.sh datashare-linux-*
```

## 📞 技术支持

如遇问题，请联系系统管理员。

---
© 2026 DataShare. All rights reserved.
README

# 设置执行权限
chmod +x "$PACKAGE_DIR"/*.sh

# 创建压缩包
echo -e "${YELLOW}创建压缩包...${NC}"
cd "$OUTPUT_DIR"
tar -czf "${PRODUCT_NAME}-linux-multi.tar.gz" "${PRODUCT_NAME}-linux-multi"

# 生成校验和
sha256sum "${PRODUCT_NAME}-linux-multi.tar.gz" > "${PRODUCT_NAME}-linux-multi.tar.gz.sha256" 2>/dev/null || \
shasum -a 256 "${PRODUCT_NAME}-linux-multi.tar.gz" > "${PRODUCT_NAME}-linux-multi.tar.gz.sha256"

# 显示结果
echo ""
echo -e "${BLUE}================================================${NC}"
echo -e "${GREEN}  打包完成！${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${YELLOW}输出文件:${NC}"
ls -lh "$PACKAGE_DIR"/
echo ""
echo -e "${YELLOW}压缩包:${NC}"
ls -lh "$OUTPUT_DIR/${PRODUCT_NAME}-linux-multi.tar.gz"
echo ""
echo -e "${GREEN}使用方法:${NC}"
echo "  1. 解压: tar -xzf ${PRODUCT_NAME}-linux-multi.tar.gz"
echo "  2. 进入目录: cd ${PRODUCT_NAME}-linux-multi"
echo "  3. 启动: ./start.sh"
echo "  4. 访问: http://127.0.0.1:8989"

