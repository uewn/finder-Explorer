#!/bin/bash
# Post-sync check: make sure the fork's customisations survived an upstream merge.
#
# Run after Tools/Upstream/sync-upstream.sh --merge finishes without conflicts.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
cd "${repo_root}"

fails=0
check() {
    local label="$1" file="$2" needle="$3"
    if grep -q -- "${needle}" "${file}" 2>/dev/null; then
        echo "✅ ${label}"
    else
        echo "❌ ${label}（${file} 里没有找到：${needle}）"
        fails=$((fails + 1))
    fi
}

echo "检查本地定制是否还在："
check "官网渠道名称是 FinderExplorer" "AppBranding.cs" "FinderExplorer"
check "应用包名是 FinderExplorer.app" "MacExplorer.csproj" "FinderExplorer.app"
check "Info.plist 显示名已改" "Platforms/MacOS/Info.plist" "FinderExplorer"
check "终端菜单不再依赖渠道开关" "ViewModels/FileListViewModel.cs" "BuildTerminalActions"
check "iTerm2 菜单项存在" "Models/BuiltInOpenWithActions.cs" "com.googlecode.iterm2"
check "终端图标是自绘的窗口形状" "Assets/Icons.cs" "public const string Terminal"
check "更新服务未连接上游服务器" "Services/Impl/AppUpdateService.cs" "_versionFeed"
check "沙盒版也能打开终端" "Platforms/MacCatalyst/Services/MacApplicationLauncherService.cs" "MacSandboxNative.OpenFiles"

if [ -f "Assets/appicon.png" ]; then
    echo "✅ 界面用图标存在（appicon.png）"
else
    echo "❌ 界面用图标缺失（Assets/appicon.png）"
    fails=$((fails + 1))
fi

if grep -q "3egirlsdream" Services/Impl/AppUpdateService.cs Views/Dialogs/SettingsDialog.axaml.cs 2>/dev/null; then
    echo "⚠️  代码里又出现了上游作者的链接，请检查是否有内容被合并回来"
fi

echo
if [ "${fails}" -eq 0 ]; then
    echo "全部检查通过。建议再跑一次测试："
    echo "  PATH=\"\${HOME}/.dotnet:\${PATH}\" dotnet test Tests/MacExplorer.Tests/MacExplorer.Tests.csproj"
else
    echo "有 ${fails} 项检查未通过，请手动核对后再打包。"
    exit 1
fi
