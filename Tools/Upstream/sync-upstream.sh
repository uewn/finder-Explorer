#!/bin/bash
# Inspect upstream changes before merging them into this fork.
#
# The fork carries local changes (branding, terminal menu, about page, update feed) that
# upstream knows nothing about. This script reports what upstream changed, flags the files
# this fork has also touched, and only merges when asked to.
#
# Usage:
#   bash Tools/Upstream/sync-upstream.sh              # report only
#   bash Tools/Upstream/sync-upstream.sh --merge      # merge upstream/main after the report
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
cd "${repo_root}"

do_merge=0
[ "${1:-}" = "--merge" ] && do_merge=1

# Files this fork deliberately changed. Upstream edits here need a human decision.
protected=(
    "AppBranding.cs"
    "Assets/Icons.cs"
    "Assets/appicon.icns"
    "Assets/appicon.png"
    "Assets/appicon.svg"
    "Platforms/MacOS/Info.plist"
    "MacExplorer.csproj"
    "Models/BuiltInOpenWithActions.cs"
    "Models/TerminalApplication.cs"
    "Services/IApplicationLauncherService.cs"
    "Services/Impl/AppUpdateService.cs"
    "Platforms/MacCatalyst/Services/MacApplicationLauncherService.cs"
    "ViewModels/FileListViewModel.cs"
    "Views/HomeItemActions.cs"
    "Views/Dialogs/SettingsDialog.axaml"
    "Views/Dialogs/SettingsDialog.axaml.cs"
    "Views/Dialogs/SettingsDialog.Pages.cs"
    "Views/Dialogs/SettingsDialog.PageControls.cs"
    "Views/Dialogs/SettingsDialog.Privacy.cs"
    "Languages/zh-CN.json"
    "Languages/en.json"
    "Languages/fr.json"
    "Languages/zh-Hant.json"
)

echo "→ 拉取上游…"
if ! git fetch --quiet upstream; then
    echo "拉取失败，请检查网络后重试。" >&2
    exit 1
fi

if ! git rev-parse --verify --quiet upstream/main >/dev/null; then
    echo "上游没有 main 分支，无法同步。" >&2
    exit 1
fi

base="$(git merge-base HEAD upstream/main)"
behind="$(git rev-list --count "${base}..upstream/main")"
ahead="$(git rev-list --count "${base}..HEAD")"

echo
echo "本地领先：${ahead} 个提交；上游领先：${behind} 个提交"
if [ "${behind}" -eq 0 ]; then
    echo "上游没有新提交，无需同步。"
    exit 0
fi

echo
echo "上游新提交："
git --no-pager log --oneline --no-decorate "${base}..upstream/main" | sed 's/^/  /'

echo
echo "上游改动的文件数：$(git diff --name-only "${base}" upstream/main | wc -l | tr -d ' ')"

# Flag overlaps: files that upstream touched and this fork also changed since the merge base.
overlap=()
for file in "${protected[@]}"; do
    if git diff --name-only "${base}" upstream/main -- "${file}" | grep -q .; then
        if git diff --name-only "${base}" HEAD -- "${file}" | grep -q .; then
            overlap+=("${file}")
        fi
    fi
done

if [ ${#overlap[@]} -gt 0 ]; then
    echo
    echo "⚠️  以下文件上游也改过、本地也改过，合并时大概率冲突，需要逐个确认："
    for file in "${overlap[@]}"; do
        echo "  - ${file}"
    done
else
    echo
    echo "✅ 上游改动没有触及本地的定制文件，合并风险低。"
fi

if [ "${do_merge}" -eq 0 ]; then
    echo
    echo "仅报告，未做任何改动。确认后执行："
    echo "  bash Tools/Upstream/sync-upstream.sh --merge"
    exit 0
fi

if [ -n "$(git status --porcelain)" ]; then
    echo
    echo "工作区有未提交改动，先提交或暂存后再合并：" >&2
    git status --short >&2
    exit 1
fi

echo
echo "→ 合并 upstream/main…"
if ! git merge --no-ff upstream/main -m "chore: 同步上游更新"; then
    echo
    echo "合并有冲突。解决后执行 git add + git commit 完成合并。" >&2
    echo "冲突文件：" >&2
    git diff --name-only --diff-filter=U >&2
    exit 1
fi

echo
echo "合并完成，正在编译验证…"
export PATH="${HOME}/.dotnet:${PATH}"
if dotnet build MacExplorer.csproj -c Debug -p:SkipMacOSNativeHelpers=true >/tmp/upstream-build.log 2>&1; then
    echo "✅ 编译通过。"
    echo "下一步：运行测试 bash Tools/Upstream/verify-after-sync.sh"
else
    echo "❌ 编译失败，最近 20 行输出：" >&2
    tail -20 /tmp/upstream-build.log >&2
    echo "可执行 git merge --abort 放弃本次合并。" >&2
    exit 1
fi
