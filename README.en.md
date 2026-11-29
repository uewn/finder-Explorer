<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>

<p align="center">
  <img src="Assets/appicon.png" width="112" alt="FinderExplorer icon">
</p>

<h1 align="center">FinderExplorer</h1>
<p align="center">A file workbench for macOS — browse, search, preview, organise and transfer in one window.</p>

## About this repository

This is a **personal fork** of [3egirlsdream/Mac-Explorer](https://github.com/3egirlsdream/Mac-Explorer).
Changes on top of upstream:

1. Renamed the product to **FinderExplorer** and replaced the app icon.
2. Right-click menus can open a terminal; iTerm2 gets its own entry when installed.
3. Trimmed the About page to remove the original author's feedback and community entries.
4. Disconnected the upstream update feed so it cannot replace this build.

The core file-manager logic is unchanged. See [LOCAL-CHANGES.md](LOCAL-CHANGES.md) for the exact
files touched and [HANDOFF.md](HANDOFF.md) for build and release instructions.

## Features

- **Multiple folders in one window**: tabs, split view and working groups with synchronised views.
- **Search and preview**: global quick search, Quick Look style preview for images, PDF, Office and media.
- **Batch work**: bulk rename workbench, archive handling, format conversion.
- **Remote and cross-device**: SFTP, LocalSend over LAN, menu bar file delivery.
- **Copilot**: drive rename, organise and convert with natural language; works with any OpenAI-compatible model.
- **Appearance**: multiple background themes, folder styles, rebindable shortcuts, four UI languages.

## Install

Requires **macOS 14 or later** (Apple Silicon). The bundle ships with its own runtime, no .NET needed.

1. Open the [releases page](https://gitee.com/zhoufangzhao/finder-explorer/releases).
2. Download the latest DMG and drag **FinderExplorer** into Applications.
3. On first launch, right-click the app and choose **Open**. If macOS reports the app is damaged:

```bash
xattr -dr com.apple.quarantine /Applications/FinderExplorer.app
```

To build from source, see [HANDOFF.md](HANDOFF.md), or simply run:

```bash
bash Tools/Distribution/rebuild-and-install.sh
```

## Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘ T` / `⌘ W` | New / close tab |
| `Control Tab` / `Control Shift Tab` | Next / previous tab |
| `⌘ L` | Focus path bar |
| `⌘ F` | Search current folder |
| `⌘ K` / `⌘ Shift F` | Global search |
| `Space` | Preview selection |
| `Esc` | Close preview or popover |
| `⌘ Z` | Undo the last file operation |
| Hold `⌘` | Show shortcut hints (enable in Settings) |

Everything is rebindable under **Settings → Shortcuts**.

## Privacy

File index, tags, ratings, settings, image analysis results and Copilot history stay on this Mac;
image analysis runs entirely locally. Network access only happens for the optional photo location
lookup, your own configured AI service, remote servers, or LocalSend.

Copilot asks for confirmation before sharing file metadata, sending document text or modifying files.
Copilot API keys, SFTP passwords and key passphrases are stored unencrypted in the local app database.

## Development

- Environment, build, test, packaging, signing, releases and upstream sync: [HANDOFF.md](HANDOFF.md).
- Local customisations: [LOCAL-CHANGES.md](LOCAL-CHANGES.md).
- Coding and design conventions: [AGENTS.md](AGENTS.md).

## License

Inherits [GNU GPL v3.0 or later](LICENSE) from upstream. Third-party notices are in
[ThirdParty/Notices](ThirdParty/Notices/README.md).
