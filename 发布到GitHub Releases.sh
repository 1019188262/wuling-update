#!/usr/bin/env bash
# 一键发布到 GitHub Releases
#
# 用法：
#   ./发布到GitHub Releases.sh 五菱车控_1.9.13_vc63.apk
#   CHANGELOG=$'新增对外版本\n优化更新检查' ./发布到GitHub Releases.sh xxx.apk
#
# 首次配置：
#   1. 安装 GitHub CLI：https://cli.github.com/
#   2. 登录：gh auth login
#   3. 仓库地址通过 WULING_REPO 传入，例如：
#      WULING_REPO=你的用户名/wuling-update
#
# 脚本会：
#   - 自动读取 APK 版本号
#   - 计算 MD5、文件大小
#   - 创建/更新 GitHub Release
#   - 上传 APK
#   - 生成 latest.json 并提交到仓库
#   - 推送到 main 分支，供 GitHub Pages 读取

set -euo pipefail

APK="${1:?用法: ./发布到GitHub Releases.sh <apk文件>}"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO="${WULING_REPO:-}"
BRANCH="${WULING_BRANCH:-main}"
PAGES_BASE="${WULING_PAGES_BASE:-}"

[ -f "$APK" ] || { echo "找不到 APK：$APK"; exit 1; }
command -v gh >/dev/null 2>&1 || {
  echo "未安装 GitHub CLI。请先安装：https://cli.github.com/"
  exit 1
}
[ -n "$REPO" ] || {
  echo "请设置 WULING_REPO，例如：WULING_REPO=你的用户名/wuling-update"
  exit 1
}

# 自动读取版本号
AAPT=""
for c in aapt aapt2 "${ANDROID_HOME:-/home/user/android-sdk}/build-tools/"*/aapt; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then AAPT="$c"; break; fi
done

if [ -n "$AAPT" ]; then
  BADGING="$("$AAPT" dump badging "$APK" 2>/dev/null | grep -m1 '^package:' || true)"
  VC="$(printf '%s\n' "$BADGING" | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p" || true)"
  VN="$(printf '%s\n' "$BADGING" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p" || true)"
else
  VC="${VERSION_CODE:-}"
  VN="${VERSION_NAME:-}"
fi

[ -n "$VC" ] && [ -n "$VN" ] || {
  echo "未能自动读取版本号，请设置 VERSION_CODE 和 VERSION_NAME"
  exit 1
}

if [ -z "${CHANGELOG:-}" ]; then
  echo "请输入更新说明，一行一条；直接回车结束："
  CHANGELOG=""
  while IFS= read -r line; do
    [ -z "$line" ] && break
    CHANGELOG="${CHANGELOG}${line}"$'\n'
  done
fi

TAG="v${VN}"
ASSET_NAME="五菱车控_${VN}_vc${VC}.apk"
MD5="$(md5sum "$APK" | awk '{print $1}')"
SIZE="$(stat -c %s "$APK")"

# GitHub Release 下载地址：
# https://github.com/OWNER/REPO/releases/download/TAG/ASSET
RELEASE_URL="https://github.com/${REPO}/releases/download/${TAG}/${ASSET_NAME}"

# 中文文件名需要 URL 编码，避免部分下载器异常
ENCODED_ASSET="$(python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))' "$ASSET_NAME")"
DOWNLOAD_URL="https://github.com/${REPO}/releases/download/${TAG}/${ENCODED_ASSET}"

# 创建或更新 Release
if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  gh release edit "$TAG" --repo "$REPO" \
    --title "五菱车控 ${VN} (vc${VC})" \
    --notes "$CHANGELOG"
else
  gh release create "$TAG" --repo "$REPO" \
    --title "五菱车控 ${VN} (vc${VC})" \
    --notes "$CHANGELOG"
fi

# 上传 APK；同名资源覆盖
gh release upload "$TAG" "$APK#${ASSET_NAME}" --repo "$REPO" --clobber

# 生成 latest.json
python3 - "$REPO_DIR/latest.json" "$VC" "$VN" "$DOWNLOAD_URL" "$MD5" "$SIZE" "$CHANGELOG" <<'PY'
import json, sys
path, vc, vn, url, md5, size, changelog = sys.argv[1:8]
lines = [x.strip() for x in changelog.splitlines() if x.strip()]
data = {
    "versionCode": int(vc),
    "versionName": vn,
    "url": url,
    "md5": md5,
    "size": int(size),
    "changelog": lines,
}
with open(path, 'w', encoding='utf-8') as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write('\n')
PY

echo "已生成 latest.json："
cat "$REPO_DIR/latest.json"

# 提交 latest.json 到仓库，供 Pages 读取
cd "$REPO_DIR"
git add latest.json
git commit -m "发布 ${VN} (vc${VC})" || true
git push origin "$BRANCH"

echo
echo "Release 地址：https://github.com/${REPO}/releases/tag/${TAG}"
if [ -n "$PAGES_BASE" ]; then
  echo "App 更新源：${PAGES_BASE}"
else
  echo "如果使用 GitHub Pages，App 更新源填："
  echo "https://你的用户名.github.io/仓库名/"
fi
