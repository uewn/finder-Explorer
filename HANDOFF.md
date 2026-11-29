# FinderExplorer 开发交接文档

> 给接手的 AI agent 或未来的自己。读完这一份加 `AGENTS.md`，就能在这个仓库里继续干活。
> 本地做了哪些定制、为什么这么改，见 `LOCAL-CHANGES.md`。

## 一分钟了解

- **是什么**：macOS 图形文件管理器（Finder 替代品），.NET 10 + Avalonia 11，发布用 NativeAOT。
- **来源**：fork 自 [3egirlsdream/Mac-Explorer](https://github.com/3egirlsdream/Mac-Explorer)，本仓库叫 FinderExplorer。
- **定制范围**：产品改名、换图标、右键打开终端、精简关于页、断开上游更新源。核心文件管理器逻辑一行没动。
- **当前版本**：`MacExplorer.csproj` 的 `<Version>`，目前 2.1.0。

## 1. 新机器环境准备

只需要 .NET 10 SDK，版本必须匹配 `global.json`（当前 `10.0.404`）。

```bash
# 官方脚本装到 ~/.dotnet（项目 AGENTS.md 也是约定这个位置）
curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
bash /tmp/dotnet-install.sh --channel 10.0 --version 10.0.404 --install-dir "$HOME/.dotnet" --no-path

# 之后每条命令前都要有 PATH
export PATH="$HOME/.dotnet:$PATH"
dotnet --version   # 期望 10.0.404
```

原生层（`.mm` / `.swift` 帮助程序）用系统自带的 Xcode Command Line Tools 编译，不需要完整 Xcode：

```bash
xcode-select -p    # /Library/Developer/CommandLineTools 即可
```

## 2. 仓库与分支

| 远程 | 地址 | 权限 | 用途 |
| --- | --- | --- | --- |
| `gitee` | `git@gitee.com:zhoufangzhao/finder-explorer.git` | 读写 | 主仓库，`main` 跟踪它 |
| `origin` | `git@github.com:uewn/finder-Explorer.git` | 读写 | GitHub 镜像 |
| `upstream` | `https://github.com/3egirlsdream/Mac-Explorer.git` | 只读 | 同步原作者更新，**永不 push** |

```bash
git push                 # 推 Gitee
git push origin main     # 再推 GitHub 镜像
```

只有 `main` 一条长期分支。改动大建议临时开分支，验证完再合回 `main`。

## 3. 日常命令

```bash
export PATH="$HOME/.dotnet:$PATH"

# 编译（不打包 app，日常改代码验证用这个，约 1 分钟）
dotnet build MacExplorer.csproj -c Debug -p:SkipMacOSNativeHelpers=true

# 测试：用项目统一入口，不要直接 dotnet test
bash Tools/Testing/run-tests.sh fast          # 快速，约 40 秒
bash Tools/Testing/run-tests.sh ui            # 加 UI 用例
bash Tools/Testing/run-tests.sh integration --area <功能>
bash Tools/Testing/run-tests.sh full          # 全量，CI 用

# 只跑某个测试类（MTP 不认 --filter，要用 --filter-class）
dotnet test Tests/MacExplorer.Tests/MacExplorer.Tests.csproj -- \
  --filter-class "MacExplorer.Tests.AppUpdateTests" --explicit on

# 打包（NativeAOT，约 4-6 分钟）
dotnet publish MacExplorer.csproj -c Release -r osx-arm64
```

**为什么强调用 `run-tests.sh`**：它按 shard 隔离并行，裸 `dotnet test` 跑全量会因临时目录冲突出现
2 个假失败（Unix socket 路径超长、磁盘页导航断言）。用统一入口时是 `1446/1448 通过，0 失败`。

判断标准：**看 `run-tests.sh fast` 是否 `failed 0`**。

## 4. 改版本号与发版

版本号只有一个来源，`MacExplorer.csproj` 第 14 行：

```xml
<Version>2.0.17</Version>
```

改完重新 publish，app 的 `CFBundleShortVersionString` 和 DMG 文件名都会跟着变。

版本号约定：**跳开上游的号段**，避免和上游版本混淆。上游是 2.0.x 递增，本地改动用
`2.1.x` 或加后缀（如 `2.0.17-local.1`）。

## 5. 打包与分发

`dotnet publish` 的产物（`bin/Release/net10.0/osx-arm64/`）：

| 文件 | 说明 |
| --- | --- |
| `FinderExplorer.app` | 应用本体（135 MB） |
| `FinderExplorer-<版本>-macos.dmg` | 安装包（57 MB） |

打包会依次执行：NativeAOT 编译 → 组装 .app（Info.plist、图标、frameworks）→ 校验第三方声明 →
签名 → 生成 DMG。

**两处容易踩的坑**：

- `Tools/Distribution/verify-notices.py` 会校验 `ThirdParty/*/NOTICE.md`，**这些文件不能改**，
  改了直接打包失败。
- 缺 Xcode 完整版时会被 `SkipMacOSNativeHelpers=true` 跳过原生帮助程序，产物能跑但没有
  缩略图/图像分析等原生能力。正式打包不要加这个参数。

安装到本机：

```bash
# 编译 + 安装一条龙
bash Tools/Distribution/rebuild-and-install.sh

# 或只装已构建好的
bash Tools/Distribution/install-local.sh
```

脚本会：退出旧实例 → 旧版移入废纸篓 → `ditto` 复制到 `/Applications` → 清 quarantine → 校验签名。

**分发到其他 Mac**：拷 DMG，拖进「应用程序」，首次右键「打开」。
若提示已损坏：`xattr -dr com.apple.quarantine /Applications/FinderExplorer.app`。

## 6. Gitee Release

**建议发**。理由：有版本归档才能回滚；DMG 有稳定下载地址；给其他 Mac 装包不用传文件。

手动方式（网页）：仓库 →「发行版」→「创建发行版」→ 填 tag（如 `v2.1.0`）→ 上传 DMG → 发布。

自动方式（需要 token）：在 Gitee「设置 → 私人令牌」生成一个带 `projects` 权限的 token，
然后：

```bash
export GITEE_TOKEN=你的token
bash Tools/Distribution/publish-gitee-release.sh          # 打 tag、建 release、传 DMG
```

脚本会自动从 `MacExplorer.csproj` 读版本、复用已存在的 tag、幂等处理重复上传。

> 注意：应用内的「检查更新」目前是关闭状态（`AppUpdateService` 的 `versionFeed` 传 null）。
> 如果你想让 App 自动检查 Gitee 上的新版本，需要额外搭一个返回版本 JSON 的接口，
> 再把 URI 传给 `AppUpdateService` 构造函数。Gitee 的 release API 不能直接用。

**仓库可见性**：仓库当前是私有的，release 里的 DMG 链接直接访问会返回 403，
必须登录 Gitee 才能下载。如果只在自己的几台 Mac 之间用，这说明足够了；
若要分享给别人，把仓库改成公开即可。

**版本号与 tag**：`v2.0.x` 这些 tag 属于上游，指向改名前的提交，不要复用。
本地发版用 `v2.1.x` 起，由发布脚本自动创建。

## 7. 同步上游（重点）

### 为什么不能直接 `git pull upstream main`

本地改了 20 多个文件（品牌、图标、终端菜单、关于页、更新源），上游随时可能改同一批文件。
直接 merge 会静默覆盖本地的定制，且 git 不会提示"这是你故意改的"。

### 正确流程

```bash
# 1. 只看不动：上游有什么新提交、会不会和本地撞车
bash Tools/Upstream/sync-upstream.sh

# 2. 确认后合并（工作区必须干净，否则脚本会拒绝）
bash Tools/Upstream/sync-upstream.sh --merge

# 3. 合并后核对本地定制还在不在
bash Tools/Upstream/verify-after-sync.sh

# 4. 回归测试
bash Tools/Testing/run-tests.sh fast
```

### 冲突怎么判断

脚本内置了「本地保护文件」清单（`Tools/Upstream/sync-upstream.sh` 顶部的 `protected` 数组，
和 `LOCAL-CHANGES.md` 对应）。合并时按三种情况处理：

| 情况 | 表现 | 处理 |
| --- | --- | --- |
| 上游没碰保护文件 | 脚本提示"风险低" | 直接合并 |
| 上游碰了保护文件 | 脚本列出文件名 | 逐个 `git diff` 看，保留本地定制，吸收上游改进 |
| 合并报冲突 | 脚本输出冲突文件 | 手动解决，`git add` 后 `git commit` 完成合并 |

**判断原则**：本地定制是「产品层」（名字、图标、菜单、关于页），上游改动是「功能层」（性能、bug、新特性）。
冲突时保留产品层的意图，把上游功能层的改动合并进来。

如果合并后发现不对：

```bash
git merge --abort          # 还没 commit 时
git reset --hard HEAD~1    # 已 commit，回到合并前（会丢这次合并）
```

### 新增本地定制时

改了新文件，**务必把它加进 `sync-upstream.sh` 的 `protected` 数组和 `verify-after-sync.sh`
的检查项**，否则下次同步会被上游覆盖而不自知。

### 这套流程验证过什么

用临时克隆模拟过两次上游更新：

- **撞保护文件**：脚本正确标出 `AppBranding.cs`，合并时按提示停下并列出冲突文件。
- **不撞保护文件**：自动合并成功，随后自动编译通过，`verify-after-sync.sh` 9 项检查全绿。

所以这套流程可以放心用，不需要每次先手工试探。

## 8. 代码导览：本地定制在哪

| 定制 | 关键文件 |
| --- | --- |
| 产品名 | `AppBranding.cs`、`Platforms/MacOS/Info.plist`、`Languages/*.json` 的 `app.store_name` |
| 打包名 | `MacExplorer.csproj` 的 `_AppBundleName` / `_ReleaseAppBundle` / `_ReleaseDMG` |
| 图标 | `Assets/appicon.icns`（应用）、`Assets/appicon.png`（界面）、`Assets/appicon.svg`（文档/网站） |
| 图标生成 | `Tools/Distribution/make-icon.py`（从 logo 图复现，见脚本头注释） |
| 终端菜单 | `ViewModels/FileListViewModel.cs` 的 `BuildTerminalActions`、`Platforms/MacCatalyst/Services/MacApplicationLauncherService.cs`、`Models/TerminalApplication.cs` |
| 终端图标 | `Assets/Icons.cs` 的 `Icons.Terminal` |
| 关于页 | `Views/Dialogs/SettingsDialog.axaml` 的 `AboutTab` 段 |
| 更新源 | `Services/Impl/AppUpdateService.cs` 的 `versionFeed` |

## 9. AI Copilot

内嵌 AI 助手，走 OpenAI 兼容协议，可接 DeepSeek / 通义 / Kimi / GLM。能力范围和配置方式见
`LOCAL-CHANGES.md` 第 7 节。代码在 `Copilot/`，能力注册表 `Copilot/AppCapabilities.cs`，
能力清单 `Copilot/CAPABILITY_AUDIT.md`。

## 10. 已知坑（踩过的，别再踩）

1. **脚本里变量后跟中文会被吞**。`echo "正在处理 $name…"` 里的 `…` 会被当成变量名的一部分，
   必须写 `${name}`。这条在多个脚本里踩过。
2. **`ThirdParty/*/NOTICE.md` 不可改**，打包校验会失败。
3. **别用裸 `dotnet test` 判断成败**，用 `Tools/Testing/run-tests.sh fast`。
4. **`dotnet test --filter` 不生效**，MTP 要用 `-- --filter-class`，跑显式用例加 `--explicit on`。
5. **App Store 版与官网版是两套构建**。`DistributionChannel.IsAppStore` 为 true 时所有系统集成
   （终端、Finder 揭示、脚本运行）都被禁，`MAC_APP_STORE` 宏控制。本仓库只发官网版。
6. **图标必须留白**。macOS 图标画布 1024、内容 824，直接铺满会显得比其他 App 大一圈。
   圆角外必须真透明，否则系统遮罩后会露出双层轮廓。
7. **`AGENTS.md` 是上游文件**。它记录的是通用开发约定，同步上游时会变。本地约定写在本文件和
   `LOCAL-CHANGES.md` 里，不要往 `AGENTS.md` 里堆本地定制。
8. **ad-hoc 签名每次重建都会变哈希**，覆盖安装后系统可能重新询问权限。属预期，不是 bug。

## 11. 编码约定

`AGENTS.md` 里已有完整约定（Commit 风格、图标来源、设计风格、组件复用、多语言、自动测试），
这里只补本地要求：

- **Commit 风格**：标题一句话，正文按 `1. ` `2. ` 编号，中文更新日志口吻，最后一行写验证方式。
- **新增可见文案**：必须同时补齐 `Languages` 下 4 个语言文件，并用 `LocalizationText.Get`。
- **新增本地定制**：同步更新 `LOCAL-CHANGES.md`、`sync-upstream.sh` 的保护清单、
  `verify-after-sync.sh` 的检查项。这三处是一套的。
- **改完必跑**：`run-tests.sh fast` 通过再提交。

## 12. 快速排障

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `dotnet: command not found` | 没加 PATH | `export PATH="$HOME/.dotnet:$PATH"` |
| 打包报 `verify-notices` 失败 | 改了 NOTICE 文件 | `git checkout -- ThirdParty/` |
| 应用启动即退 | 签名损坏或架构不符 | `codesign --verify --strict`；确认 `-r osx-arm64` |
| 右键没有终端项 | 路径不在本地或处于归档/远程视图 | 检查 `BuildTerminalActions` 的过滤条件 |
| 设置页图标空白 | `Assets/appicon.png` 没进 AvaloniaResource | 检查 csproj 的 `Exclude` 规则 |
| 启动后两个实例 | 旧版还在跑 | `pkill -f "FinderExplorer.app/Contents/MacOS/"` |
