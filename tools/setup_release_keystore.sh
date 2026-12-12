#!/usr/bin/env bash
# V4.0 正式 Android 签名密钥一键生成脚本（路线图 6.4）
# 用法：bash tools/setup_release_keystore.sh
# 生成后的 .keystore 请妥善保存在本地安全位置，切勿提交到公开 Git 仓库！
set -euo pipefail

KEYSTORE_PATH="${1:-$HOME/.android/nekketsu-zombie-release.keystore}"
ALIAS="${2:-nekketsu}"
STOREPASS="${3:-}"

mkdir -p "$(dirname "$KEYSTORE_PATH")"

if [ -f "$KEYSTORE_PATH" ]; then
  echo "已存在正式签名密钥：$KEYSTORE_PATH"
else
  if [ -z "$STOREPASS" ]; then
    STOREPASS="$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9' | head -c 20)"
    echo "已自动生成随机强密码：$STOREPASS"
  fi
  keytool -genkeypair -v \
    -keystore "$KEYSTORE_PATH" \
    -alias "$ALIAS" \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "$STOREPASS" -keypass "$STOREPASS" \
    -dname "CN=Nekketsu Zombie,OU=Indie,O=HotBlood,L=Tokyo,ST=Tokyo,C=JP"
  echo "正式签名密钥已生成：$KEYSTORE_PATH"
fi

echo ""
echo "=== 请在 GitHub 仓库 Settings -> Secrets and variables -> Actions 中添加以下 3 个 Secret ==="
echo "1. ANDROID_KEYSTORE_USER : $ALIAS"
echo "2. ANDROID_KEYSTORE_PASS : ${STOREPASS:-<你设置时的密码>}"
echo "3. ANDROID_KEYSTORE_BASE64 : (下面一行完整复制)"
base64 -w 0 "$KEYSTORE_PATH" 2>/dev/null || base64 "$KEYSTORE_PATH" | tr -d '\n'
echo ""
echo "配置完成后，每次推送 main 或打 tag，GitHub Actions 将自动导出正式签名 APK，后续更新可直接覆盖安装无需卸载。"
