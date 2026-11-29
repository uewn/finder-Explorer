# 本地定制说明（FinderExplorer）

这个仓库是 [3egirlsdream/Mac-Explorer](https://github.com/3egirlsdream/Mac-Explorer) 的 fork，
在此基础上做了品牌改名、图标替换、终端右键菜单、关于页裁剪和更新源断开。本文件记录这些改动，
以便同步上游时对照检查。

## 1. 品牌与图标

| 项目 | 位置 | 说明 |
| --- | --- | --- |
| 显示名称 | `AppBranding.cs`、`Languages/*.json` 的 `app.store_name` | 官网渠道与商店渠道都返回 `FinderExplorer` |
| 应用包名 | `MacExplorer.csproj` 的 `_AppBundleName` / `_ReleaseAppBundle` / `_ReleaseDMG` | `FinderExplorer.app`、`FinderExplorer-<版本>-macos.dmg` |
| 系统显示名 | `Platforms/MacOS/Info.plist` | `CFBundleDisplayName` / `CFBundleName` / 版权 |
| 应用图标 | `Assets/appicon.icns` | 由 `简约文件夹logo设计 (1).png` 生成，1024 画布留白 824 |
| 界面图标 | `Assets/appicon.png` | 设置页与关于页的界面展示（28px / 64px） |
| 网站图标 | `Assets/appicon.svg` | 内嵌同一张 PNG，供 README 与网站使用 |

生成图标的脚本思路：四角 floodfill 去掉浅色背景 → 腐蚀 3px 去掉抗锯齿白边 →
裁到内容 → 缩到 824 贴 1024 透明画布 → `iconutil` 打包。

**没有改**的技术标识：程序集名 `MacExplorer`、可执行文件名、bundle id、LocalSend 证书 CN。
改这些会牵连更新校验、配对指纹和升级路径，收益为零。

## 2. 终端右键菜单

- `Models/TerminalApplication.cs`：终端应用的描述模型。
- `IApplicationLauncherService.InstalledTerminalApplications`：返回已安装终端，系统终端永远在列，
  装了 iTerm2 就多一项，30 秒缓存刷新。
- `MacApplicationLauncherService.OpenInTerminalAsync(dir, bundleId)`：
  沙盒版用 `NSWorkspace` 把文件夹 URL 交给终端（等价 `open -a Terminal <dir>`），
  官网版走 `open -a`。
- `FileListViewModel.BuildTerminalActions`：文件、目录、空白处、废纸篓、标签条目都会带上终端入口，
  不受「打开方式」设置和分发渠道影响。归档、远程路径、AI 页、标签空白处没有真实目录，跳过。
- `Views/HomeItemActions.AppendTerminalItems`：首页卡片与收藏夹右键也能打开终端。
- `Assets/Icons.cs` 的 `Icons.Terminal`：自绘的「窗口 + `>_`」图标，作为原生图标加载前的兜底。

菜单项会异步加载 Terminal／iTerm2 的真实应用图标覆盖 SVG，看起来和它要启动的 App 一致。

## 3. 关于页与隐私入口

`Views/Dialogs/SettingsDialog.axaml` 的关于页删除了上游作者专属的内容：
GitHub 反馈入口、给个好评（跳转作者仓库／商店）、反馈群二维码、隐私政策外链。
保留：应用信息卡、版本号、检查更新、订阅（仅商店版）、版权。

对应清理了 `OnFeedback` / `OnReview` / `RefreshReviewButton` / `OnPrivacyPolicy` 及
`SettingsDialog.Pages.cs`、`SettingsDialog.PageControls.cs` 里的引用，
测试 `AppUpdateTests` 中针对 `PrivacyPolicyStatus` 的断言也一并移除。

## 4. 更新检查

`Services/Impl/AppUpdateService.cs` 不再请求上游作者的版本接口（那会把应用替换成作者的版本）。
现在通过构造参数 `versionFeed` 决定：

- 生产构建传 `null` → 检查更新时直接返回「当前已是最新版本」，不联网。
- 测试传一个假地址验证解析逻辑，`AppUpdateTests` 已按此调整。

将来若自己搭了发布源，把 URI 传进构造函数即可恢复自动更新。

## 5. 签名与安装

本机没有 Apple Developer 证书，构建产物是 **ad-hoc 签名**。这足够在自己几台 Mac 上运行，
但有两个已知特征：

1. 首次打开会被 Gatekeeper 拦一次，右键「打开」即可，之后正常。
2. ad-hoc 签名的哈希每次重新构建都会变，覆盖安装后系统可能重新询问磁盘／文稿／网络权限。

脚本：

```bash
# 编译 + 安装到 /Applications（约 4-6 分钟，自动清 quarantine、旧版移到废纸篓）
bash Tools/Distribution/rebuild-and-install.sh

# 只安装已有的构建产物
bash Tools/Distribution/install-local.sh
```

分发到其他 Mac：把 `FinderExplorer-<版本>-macos.dmg` 拷过去，拖进「应用程序」，
首次右键打开。若提示「已损坏」或「无法验证开发者」，在终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/FinderExplorer.app
```

想要彻底免打扰（双击即开、权限稳定），需要 Apple Developer Program（99 美元/年）签
Developer ID 并公证。有账号后把证书装进钥匙串，`Tools/Distribution/sign-app.sh` 会自动使用。

## 6. 同步上游

上游：`https://github.com/3egirlsdream/Mac-Explorer`（已配置为 `upstream` remote）。

```bash
# 只看上游有什么新东西、会不会撞车（不改动任何文件）
bash Tools/Upstream/sync-upstream.sh

# 确认后再合并，合并完自动编译
bash Tools/Upstream/sync-upstream.sh --merge

# 合并后检查本地定制是否还完整
bash Tools/Upstream/verify-after-sync.sh
```

`sync-upstream.sh` 内置了本文件的「保护清单」：上游改到清单里的文件时会单独标红，
提示逐个确认；工作区有未提交改动时拒绝合并，避免把本地改动冲掉。

## 7. Copilot（AI 助手）

设置里的 Copilot 页是应用内置的 AI 助手，走 **OpenAI 兼容**协议
（`OpenAI.Chat.ChatClient` + 自定义 `Endpoint`），因此可以直接接国内大模型。

### 它能做什么

接入了 75 个内置能力，模型通过查询能力目录按需发现，覆盖：

- **文件与搜索**：浏览、搜索、正文提取、单项／批量重命名、移动、复制、删除、评分
- **导航与预览**：前后跳转、新标签／窗口、分屏、视图切换、排序分组、预览与信息面板
- **标签与收藏**：标签的查询／创建／改名／删除／固定／上色，收藏文件夹
- **压缩与转换**：压缩包列表与解压、插件提供的格式转换
- **插件 / SFTP**：插件安装启停、远程连接
- **设置与脚本**：常用显示设置、脚本命令运行

另有 4 个内置技能：`batch-rename`（批量重命名）、`convert-files`（转换文件）、
`organize-files`（整理文件）、`summarize-files`（归纳文件内容）。

删除、移动、发送正文这类有副作用的操作会先弹确认，不会静默执行。

### 接国内模型

在「设置 → Copilot」里填三项即可（Endpoint 是 base_url，要与官方示例一致，通常带 `/v1`）：

| 服务商 | API 地址 | 模型名示例 |
| --- | --- | --- |
| DeepSeek | `https://api.deepseek.com/v1` | `deepseek-v4-flash`（快、便宜）、`deepseek-v4-pro`（更强） |
| 通义千问 | `https://dashscope.aliyuncs.com/compatible-mode/v1` | `qwen-plus`、`qwen-max` |
| Kimi | `https://api.moonshot.cn/v1` | `moonshot-v1-8k` 等 |
| 智谱 GLM | `https://open.bigmodel.cn/api/paas/v4` | `glm-4-plus` |

模型名以各家控制台当前的列表为准，服务商会不定期改名或下线旧模型。

**要求**：所选模型必须支持 function calling（工具调用）。DeepSeek、通义、Kimi、GLM 的主流模型都支持；
纯文本补全类模型无法驱动这些能力。

**建议**：日常整理文件用 DeepSeek Flash 就够，便宜且工具调用稳定；需要长文本归纳再换 Pro 或 Qwen-Max。

**隐私**：开启后，文件路径、选中项和必要的正文片段会随请求发给你配置的服务商；
发送文件正文前会单独征求确认。API Key 存在应用本地数据库里，未额外加密。

## 8. 代码托管

| 远程 | 地址 | 用途 |
| --- | --- | --- |
| `gitee` | `git@gitee.com:zhoufangzhao/finder-explorer.git` | 主仓库，`main` 跟踪它 |
| `origin` | `git@github.com:uewn/finder-Explorer.git` | GitHub 镜像 |
| `upstream` | `https://github.com/3egirlsdream/Mac-Explorer.git` | 只读，用于同步原作者更新 |

日常提交后推两端：

```bash
git push                 # 推到 Gitee（main 的 upstream 是 gitee/main）
git push origin main     # 再推到 GitHub 镜像
```

`upstream` 永远不要 push。

