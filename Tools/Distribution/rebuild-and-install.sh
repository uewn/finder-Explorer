#!/bin/bash
# Rebuild FinderExplorer and install it into /Applications in one step.
#
# Usage: bash Tools/Distribution/rebuild-and-install.sh [--open]
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
export PATH="${HOME}/.dotnet:${PATH}"

if ! command -v dotnet >/dev/null 2>&1; then
    echo "未找到 dotnet，请先安装 .NET 10 SDK 到 ${HOME}/.dotnet" >&2
    exit 1
fi

echo "正在编译并打包（约 4-6 分钟）…"
cd "${repo_root}"
dotnet publish MacExplorer.csproj -c Release -r osx-arm64

echo
bash "${script_dir}/install-local.sh" "$@" "${repo_root}/bin/Release/net10.0/osx-arm64/FinderExplorer.app"
