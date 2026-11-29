<p align="center"><strong>简体中文</strong> · <a href="README.en.md">English</a></p>

<p align="center">
  <img src="Assets/appicon.png" width="112" alt="FinderExplorer 图标">
</p>

<h1 align="center">FinderExplorer</h1>
<p align="center">为 macOS 打造的文件工作台——浏览、搜索、预览、整理与传输，一个窗口搞定。</p>

## 关于这个仓库

这是基于 [3egirlsdream/Mac-Explorer](https://github.com/3egirlsdream/Mac-Explorer) 的**个人定制版本**，
在原项目基础上做了这些改动：

1. 产品更名为 **FinderExplorer**，更换应用图标。
2. 右键菜单支持在终端中打开，安装了 iTerm2 时会自动多出对应入口。
3. 精简「关于」页面，移除原作者专属的反馈与社群入口。
4. 断开原作者的更新源，避免检查更新时被替换回上游版本。

文件管理器的核心逻辑没有改动。具体改了哪些文件见 [LOCAL-CHANGES.md](LOCAL-CHANGES.md)，
开发与打包流程见 [HANDOFF.md](HANDOFF.md)。

## 主要功能

- **一窗多目录**：页签、左右分屏与工作组，同一目录多视图同步浏览。
- **搜索与预览**：全局快速搜索、空格预览图片／PDF／Office／音视频，正文提取可搜文件内容。
- **批量整理**：批量重命名工作台、压缩解压、格式转换。
- **远程与跨设备**：SFTP 连接、LocalSend 局域网互传、菜单栏文件速递。
- **Copilot 文件助手**：用自然语言驱动重命名、整理、转换，支持接入 OpenAI 兼容的大模型。
- **外观定制**：多套背景主题与文件夹样式、可改键的快捷键、四语言界面。

## 安装

需要 **macOS 14 或更新版本**（Apple Silicon）。安装包已内置运行环境，下载即用，无需安装 .NET。

1. 打开 [发布页](https://gitee.com/zhoufangzhao/finder-explorer/releases)。
2. 下载最新 DMG，把 **FinderExplorer** 拖进「应用程序」。
3. 首次打开请右键选择「打开」。若提示「已损坏」，在终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/FinderExplorer.app
```

也可以自己从源码构建，见 [HANDOFF.md](HANDOFF.md) 第 3 节，或直接运行：

```bash
bash Tools/Distribution/rebuild-and-install.sh
```

## 常用快捷键

| 快捷键 | 说明 |
| --- | --- |
| `⌘ T` / `⌘ W` | 新建／关闭标签页 |
| `Control Tab` / `Control Shift Tab` | 下一个／上一个标签页 |
| `⌘ L` | 聚焦路径栏 |
| `⌘ F` | 在当前目录搜索 |
| `⌘ K` / `⌘ Shift F` | 打开全局搜索 |
| `Space` | 空格预览选中的文件或文件夹 |
| `Esc` | 关闭预览或弹出面板 |
| `⌘ Z` | 撤销最近的文件操作 |
| 长按 `⌘` | 显示快捷键提示（需在设置中开启） |

所有操作都可以在 **设置 → 快捷键** 中重新绑定。

## 隐私

文件索引、标签、评分、设置、图片识别结果和 Copilot 会话记录都保存在本机，图片分析完全在本地完成。
只有当你主动使用照片地点解析、自己配置的 AI 服务、远程服务器或 LocalSend 时，才会连接对应服务。

Copilot 在分享文件信息、发送正文或修改文件前都会先请求确认。需要注意的是，本地保存的 Copilot API Key、
SFTP 密码与私钥口令存在应用数据库中，未做额外加密。

## 开发

- 环境准备、构建、测试、打包、签名、发版、同步上游：见 [HANDOFF.md](HANDOFF.md)。
- 本地定制清单：见 [LOCAL-CHANGES.md](LOCAL-CHANGES.md)。
- 通用编码与设计约定：见 [AGENTS.md](AGENTS.md)。

## 许可证

沿用上游的 [GNU GPL v3.0 或更新版本](LICENSE)。第三方许可声明汇总在
[ThirdParty/Notices](ThirdParty/Notices/README.md)。
