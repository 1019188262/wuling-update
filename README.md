# 五菱车控 GitHub Releases 更新源

APK 上传到 GitHub Releases，仓库里只保留 `latest.json`。

## 目录结构

```text
latest.json
发布到GitHub Releases.sh
_headers
```

## 首次准备

1. 安装 GitHub CLI：

```bash
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
sudo apt install gh
```

2. 登录：

```bash
gh auth login
```

3. 创建公开仓库，例如 `wuling-update`，并把本目录推到 `main`。

4. 开启 GitHub Pages：

```text
Settings → Pages → Deploy from a branch → main / root
```

## 发布命令

```bash
cd 五菱GitHub更新源

WULING_REPO=你的用户名/wuling-update \
WULING_PAGES_BASE=https://你的用户名.github.io/wuling-update/ \
CHANGELOG=$'新增对外版本\n优化更新检查' \
./发布到GitHub\ Releases.sh /path/to/五菱车控_1.9.13_vc63.apk
```

脚本会自动完成：

- 读取 APK 的 `versionName`、`versionCode`
- 计算 MD5 和文件大小
- 创建或更新 `v1.9.13` Release
- 上传 APK
- 生成 `latest.json`
- 提交并推送到 `main`

## App 更新源

```text
https://你的用户名.github.io/wuling-update/
```

App 会读取：

```text
https://你的用户名.github.io/wuling-update/latest.json
```

`latest.json` 中的下载地址指向 GitHub Releases：

```json
{
  "versionCode": 63,
  "versionName": "1.9.13",
  "url": "https://github.com/你的用户名/wuling-update/releases/download/v1.9.13/五菱车控_1.9.13_vc63.apk",
  "md5": "...",
  "size": 12345678,
  "changelog": ["新增对外版本", "优化更新检查"]
}
```

## 注意

- 仓库必须公开，否则匿名用户无法下载 Release。
- GitHub Releases 单个附件限制为 2 GB，普通 APK 足够。
- 国内访问 GitHub 下载可能较慢；如果后续需要稳定下载，可把 Release 附件同步到对象存储或 CDN。
- 如果 APK 文件名含中文导致下载异常，可把脚本中的 `ASSET_NAME` 改成英文，例如 `wuling-car-1.9.13-vc63.apk`。
