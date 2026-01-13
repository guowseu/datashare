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
