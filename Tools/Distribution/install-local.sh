#!/bin/bash
# Install the locally built FinderExplorer.app into /Applications and clear the
# quarantine flag, so it can be launched without Gatekeeper complaints.
#
# Usage:
#   bash Tools/Distribution/install-local.sh                 # install the Release build
#   bash Tools/Distribution/install-local.sh path/to/app     # install a specific bundle
#   bash Tools/Distribution/install-local.sh --open          # install and launch
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
app_name="FinderExplorer.app"
open_after=0
source_app=""

for arg in "$@"; do
    case "${arg}" in
        --open) open_after=1 ;;
        *) source_app="${arg}" ;;
    esac
done

if [ -z "${source_app}" ]; then
    source_app="${repo_root}/bin/Release/net10.0/osx-arm64/${app_name}"
fi

if [ ! -d "${source_app}" ]; then
    echo "找不到构建产物：${source_app}" >&2
    echo "请先执行：PATH=\"\${HOME}/.dotnet:\${PATH}\" dotnet publish MacExplorer.csproj -c Release -r osx-arm64" >&2
    exit 1
fi

destination="/Applications/${app_name}"

# Quit a running copy first; otherwise macOS keeps the old bundle in memory.
if pgrep -f "${destination}/Contents/MacOS/" >/dev/null 2>&1; then
    echo "正在退出已运行的 ${app_name}…"
    pkill -f "${destination}/Contents/MacOS/" || true
    sleep 1
fi

# Move the previous copy to the Trash instead of deleting it outright.
if [ -d "${destination}" ]; then
    trash_dir="${HOME}/.Trash"
    mkdir -p "${trash_dir}"
    backup="${trash_dir}/$(basename "${destination}" .app)-$(date +%Y%m%d-%H%M%S).app"
    echo "旧版本移到废纸篓：${backup}"
    mv "${destination}" "${backup}"
fi

echo "正在安装到 ${destination} …"
/usr/bin/ditto "${source_app}" "${destination}"

# A downloaded/transferred build carries a quarantine flag; clearing it here means the
# app opens without the "unidentified developer" block on this machine.
/usr/bin/xattr -dr com.apple.quarantine "${destination}" 2>/dev/null || true

# Ad-hoc signatures are valid but not notarised: make sure the bundle still verifies.
if ! /usr/bin/codesign --verify --strict "${destination}" 2>/dev/null; then
    echo "警告：签名校验未通过，应用可能无法启动。" >&2
fi

echo "完成：${destination}"
if [ "${open_after}" -eq 1 ]; then
    open "${destination}"
fi
