#!/bin/bash
# Publish a Gitee release for the current version, with the built DMG attached.
#
# Needs a Gitee personal access token with `projects` scope:
#   Gitee → 设置 → 私人令牌 → 生成新令牌
#   export GITEE_TOKEN=xxxxxxxx
#
# Usage:
#   bash Tools/Distribution/publish-gitee-release.sh            # tag + release + DMG
#   bash Tools/Distribution/publish-gitee-release.sh --dry-run  # show what would happen
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
cd "${repo_root}"

owner="zhoufangzhao"
repo="finder-explorer"
api="https://gitee.com/api/v5/repos/${owner}/${repo}"
dry_run=0
[ "${1:-}" = "--dry-run" ] && dry_run=1

version=$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' MacExplorer.csproj | head -1)
if [ -z "${version}" ]; then
    echo "无法从 MacExplorer.csproj 读取版本号。" >&2
    exit 1
fi
tag="v${version}"
app="bin/Release/net10.0/osx-arm64/FinderExplorer.app"
dmg="bin/Release/net10.0/osx-arm64/FinderExplorer-${version}-macos.dmg"

echo "版本：${version}    tag：${tag}"
echo

if [ ! -f "${dmg}" ]; then
    echo "找不到安装包：${dmg}" >&2
    echo "请先执行：export PATH=\"\$HOME/.dotnet:\$PATH\" && dotnet publish MacExplorer.csproj -c Release -r osx-arm64" >&2
    exit 1
fi

if [ -z "${GITEE_TOKEN:-}" ] && [ "${dry_run}" -eq 0 ]; then
    echo "缺少 GITEE_TOKEN。生成方式：Gitee → 设置 → 私人令牌（勾选 projects）。" >&2
    echo "export GITEE_TOKEN=你的token" >&2
    exit 1
fi

if [ "${dry_run}" -eq 1 ]; then
    echo "[dry-run] 将执行："
    echo "  1. 打 tag ${tag} 并推送到 gitee"
    echo "  2. 创建 release「FinderExplorer ${version}」"
    echo "  3. 上传附件 ${dmg}"
    exit 0
fi

# 1. Tag: create locally when missing, always push to Gitee.
if ! git rev-parse -q --verify "refs/tags/${tag}" >/dev/null; then
    echo "→ 创建 tag ${tag}"
    git tag -a "${tag}" -m "FinderExplorer ${version}"
fi
echo "→ 推送 tag 到 Gitee"
git push gitee "refs/tags/${tag}" || true

# 2. Release: reuse when the tag already has one.
echo "→ 查询 release"
release_json=$(curl -sS --max-time 30 -X GET "${api}/releases/tags/${tag}" \
    -d "access_token=${GITEE_TOKEN}")
release_id=$(printf '%s' "${release_json}" | python3 -c \
    'import json,sys; d=json.load(sys.stdin); print(d.get("id",""))' 2>/dev/null)

if [ -z "${release_id}" ]; then
    echo "→ 创建 release"
    notes=$(cat <<RELEASE_NOTES
FinderExplorer ${version}

基于上游 Mac-Explorer 的本地定制版本，本版内容：

1. 品牌更名为 FinderExplorer，更换应用图标。
2. 右键菜单支持在终端中打开，装了 iTerm2 时自动出现对应入口。
3. 精简关于页，移除上游作者专属的反馈与社群入口。
4. 断开上游更新源，避免检查更新时被作者版本覆盖。

安装：下载 DMG，拖入「应用程序」，首次打开请右键选择「打开」。
详细改动与开发说明见仓库根目录的 LOCAL-CHANGES.md 与 HANDOFF.md。
RELEASE_NOTES
)
    created=$(curl -sS --max-time 60 -X POST "${api}/releases" \
        -d "access_token=${GITEE_TOKEN}" \
        --data-urlencode "tag_name=${tag}" \
        --data-urlencode "name=FinderExplorer ${version}" \
        --data-urlencode "body=${notes}" \
        -d "target_commitish=main" -d "prerelease=false")
    release_id=$(printf '%s' "${created}" | python3 -c \
        'import json,sys; d=json.load(sys.stdin); print(d.get("id",""))' 2>/dev/null)
    if [ -z "${release_id}" ]; then
        echo "创建 release 失败，服务端返回：" >&2
        printf '%s\n' "${created}" >&2
        exit 1
    fi
else
    echo "  release 已存在（id=${release_id}），复用它"
fi

# 3. Attachment: skip when a file with the same name is already attached.
existing=$(curl -sS --max-time 30 -X GET "${api}/releases/${release_id}/attach_files" \
    -d "access_token=${GITEE_TOKEN}" | python3 -c \
    'import json,sys
try:
    files = json.load(sys.stdin)
except Exception:
    files = []
print("\n".join(f.get("name","") for f in files))' 2>/dev/null)

if printf '%s' "${existing}" | grep -qx "$(basename "${dmg}")"; then
    echo "  附件已存在，跳过上传"
else
    echo "→ 上传 $(basename "${dmg}")"
    uploaded=$(curl -sS --max-time 600 -X POST "${api}/releases/${release_id}/attach_files" \
        -F "access_token=${GITEE_TOKEN}" \
        -F "file=@${dmg}")
    if ! printf '%s' "${uploaded}" | grep -q '"name"'; then
        echo "上传失败，服务端返回：" >&2
        printf '%s\n' "${uploaded}" | head -20 >&2
        exit 1
    fi
fi

echo
echo "完成：https://gitee.com/${owner}/${repo}/releases/tag/${tag}"
