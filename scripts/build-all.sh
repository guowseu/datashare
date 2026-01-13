#!/bin/bash
#
# DataShare 跨平台打包脚本
# 使用方法: ./scripts/build-all.sh [version]
#

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 项目根目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_ROOT"

# 版本号（可通过参数传入）
VERSION=${1:-$(go run build.go version)}
OUTPUT_DIR="$PROJECT_ROOT/dist"

# 要构建的平台列表
PLATFORMS=(
    "linux/amd64"
    "linux/arm64"
    "linux/arm"
    "linux/386"
    "darwin/amd64"
    "darwin/arm64"
    "windows/amd64"
    "windows/386"
    "windows/arm64"
    "freebsd/amd64"
    "freebsd/arm64"
)

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}  DataShare 跨平台打包工具${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${GREEN}版本:${NC} $VERSION"
echo -e "${GREEN}输出目录:${NC} $OUTPUT_DIR"
echo ""

# 创建输出目录
mkdir -p "$OUTPUT_DIR"

# 清理旧的构建
echo -e "${YELLOW}清理旧的构建文件...${NC}"
rm -rf "$OUTPUT_DIR"/*

# 记录构建结果
SUCCESS_COUNT=0
FAIL_COUNT=0
FAILED_PLATFORMS=""

# 构建每个平台
for PLATFORM in "${PLATFORMS[@]}"; do
    GOOS=${PLATFORM%/*}
    GOARCH=${PLATFORM#*/}
    
    echo ""
    echo -e "${BLUE}----------------------------------------${NC}"
    echo -e "${YELLOW}构建:${NC} $GOOS/$GOARCH"
    
    # 确定输出文件扩展名和打包格式
    if [ "$GOOS" = "windows" ]; then
        EXT=".exe"
        ARCHIVE_TYPE="zip"
    else
        EXT=""
        ARCHIVE_TYPE="tar"
    fi
    
    # 构建
    BUILD_START=$(date +%s)
    
    if go run build.go -goos "$GOOS" -goarch "$GOARCH" "$ARCHIVE_TYPE" 2>&1; then
        BUILD_END=$(date +%s)
        BUILD_TIME=$((BUILD_END - BUILD_START))
        
        # 移动生成的包到 dist 目录
        if [ "$ARCHIVE_TYPE" = "zip" ]; then
            mv datashare-*.zip "$OUTPUT_DIR/" 2>/dev/null || true
        else
            mv datashare-*.tar.gz "$OUTPUT_DIR/" 2>/dev/null || true
        fi
        
        echo -e "${GREEN}✓ 成功${NC} (${BUILD_TIME}s)"
        ((SUCCESS_COUNT++))
    else
        echo -e "${RED}✗ 失败${NC}"
        ((FAIL_COUNT++))
        FAILED_PLATFORMS="$FAILED_PLATFORMS $GOOS/$GOARCH"
    fi
done

# 生成校验和
echo ""
echo -e "${BLUE}----------------------------------------${NC}"
echo -e "${YELLOW}生成校验和...${NC}"
cd "$OUTPUT_DIR"

# 生成 SHA256 校验和
if command -v sha256sum &> /dev/null; then
    sha256sum datashare-* > SHA256SUMS.txt 2>/dev/null || true
elif command -v shasum &> /dev/null; then
    shasum -a 256 datashare-* > SHA256SUMS.txt 2>/dev/null || true
fi

# 生成 MD5 校验和
if command -v md5sum &> /dev/null; then
    md5sum datashare-* > MD5SUMS.txt 2>/dev/null || true
elif command -v md5 &> /dev/null; then
    md5 datashare-* > MD5SUMS.txt 2>/dev/null || true
fi

echo -e "${GREEN}✓ 校验和已生成${NC}"

# 显示构建结果
echo ""
echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}  构建完成${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${GREEN}成功:${NC} $SUCCESS_COUNT 个平台"
if [ $FAIL_COUNT -gt 0 ]; then
    echo -e "${RED}失败:${NC} $FAIL_COUNT 个平台 ($FAILED_PLATFORMS)"
fi

echo ""
echo -e "${YELLOW}输出文件:${NC}"
ls -lh "$OUTPUT_DIR"

echo ""
echo -e "${GREEN}所有文件已保存到:${NC} $OUTPUT_DIR"

