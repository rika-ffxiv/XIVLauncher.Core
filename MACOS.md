# XIVLauncher.Core macOS 分支说明

本分支（`mac`，基于 ottercorp `cn`）是在 macOS（Apple Silicon）上运行国服 FFXIV 的个人适配分支。游戏经 Rosetta 2 + Wine 11 + DXMT v0.72（D3D11→Metal）运行；Dalamud 换用 Soil 社区分发（无插件封禁）。

## 改动清单

### 主仓库（XIVLauncher.Core）

| 文件 | 改动 |
|---|---|
| `src/XIVLauncher.Core/Program.cs` | macOS 默认值修正：`DxmtEnabled` 默认开（原默认关会导致走 DXVK/MoltenVK 老路径）；`ESyncEnabled` 默认关（与 MSync 同开会造成数秒级同步原语停顿，见下）。`ShowWindow`/`HideWindow` 改为标志位编组到主线程执行——AppKit 要求窗口操作必须在主线程，原先后台线程直调导致"游戏启动后窗口不隐藏、不响应关闭" |
| `src/XIVLauncher.Core/Components/MainPage/MainPage.cs` | 移除超域旅行的本地监听和插件启动参数。登录页的大区选择用于查询补丁及连接该区的游戏 Lobby |
| `src/XIVLauncher.Common.Unix/Compatibility/CompatibilityTools.cs` | macOS managed Wine 改为版本化 `wine-11.0` 目录，从 R2 下载 Wine 11；旧 XOM 5.3.1 `wine/` 缓存不覆盖 |
| `src/XIVLauncher.Common.Unix/Compatibility/Dxmt.cs` | DXMT 改为版本化 `dxmt-wine11-v0.72` 目录，从 R2 下载匹配 Wine 11 的 DXMT v0.72；旧 XOM 5.3.1 缓存不覆盖 |
| `src/XIVLauncher.Core/Resources/libsdl2.dylib` | 仓库自带的 2022 年旧版 SDL2 → 官方 SDL2 2.32.10 universal（x86_64+arm64）。旧版在 macOS 26 上窗口事件投递异常 |

### 子模块（lib/FFXIVQuickLauncher，本地 `mac` 分支）

| 文件 | 改动 |
|---|---|
| `Util/ServerAddress.cs` | Soil 静态分发地址（Dalamud、资产）；.NET 运行时与上游 `RuntimeInfos.RUNTIME_VERSION` 同步为 `10.0.1`，移除旧 `runtimeInfo` 请求 |
| `Dalamud/DalamudSettings.cs` | 将旧 `gh.atmoomen.top` 插件主库迁移至 `https://plugins.atmoomen.top/pluginmaster.json`；迁移前备份配置，保留自定义主库 |
| `Dalamud/DalamudUpdater.cs` | Dalamud 更新源从 OtterCorp aonyx API 换成 Soil 静态分发：`RELEASE` 版本号 → `{版本}/latest.7z` → `hashes.json` MD5 校验。删除 StgCode 校验、beta track 逻辑、运行时哈希端点（Soil 无对应物，退化为版本号+目录存在性判断） |
| `Dalamud/DalamudLauncher.cs` | 删除 `SupportedGameVer` 游戏版本强校验（`ReCheckVersion` 只查更新器状态）、`CanRunDalamud` 的联网检查、`REMOTE_BASE` 常量 |
| `Dalamud/AssetManager.cs` | Dalamud 资产（UIRes、字体等）换源到 Soil：`assets/RELEASE` + `assets/{版本}/assetCN.json` 清单 + `files/` 下载。注意清单内嵌版本号滞后，以 RELEASE 文本为准 |

### 环境（非代码，首次部署已完成）

- managed Wine：Wine 11 包（启动器自动下载至 `~/.xlcore_cn/compatibilitytool/beta/wine-11.0/`）；prefix：`~/.xlcore_cn/wineprefix`。Custom Wine 配置不受该迁移影响。
- managed DXMT：DXMT v0.72 下载至 `~/.xlcore_cn/compatibilitytool/dxmt/dxmt-wine11-v0.72/`；Wine 包内同时提供 `winemetal.dll` / `winemetal.so` 桥接库。
- **注意**：存储根目录是 `~/.xlcore_cn`（`Storage.cs` 在非 Windows 用 `~/.{appName}`），不是 `~/.config`
- prefix 已配置：Noto Sans CJK 字体 + 常用中文字体替换（FontSubstitutes）；`LeftCommandIsCtrl=y`/`RightCommandIsCtrl=y`（Command 映射为 Ctrl）
- 手动在终端运行 wine 程序必须带全环境变量，否则 `Floating point exception: 8`：
  `WINEPREFIX=~/.xlcore_cn/wineprefix WINEDEBUG=-all LANG=en_US WINEESYNC=0 WINEMSYNC=1 WINEFSYNC=0`
- 已对 `game-data/` 和 `~/.xlcore_cn/` 关闭 Spotlight 索引（`.metadata_never_index`）

## 构建

游戏补丁下载依赖 Homebrew 提供的 `aria2c`。Apple Silicon 原生 Homebrew 与 Intel Homebrew 均可：

```bash
brew install aria2
```

```bash
export PATH="$HOME/.dotnet:$PATH"   # .NET SDK 10.0.x（brew 或官方脚本安装均可）
cd src/XIVLauncher.Core
dotnet publish -r osx-arm64 --sc -c Release -o ./dist/osx-arm64
./dist/osx-arm64/XIVLauncher.Core
```

`osx-arm64` 为当前日常构建（原生运行）；`osx-x64` 亦可编译（经 Rosetta）。

日常入口为仓库根目录的 `Launch.command`，固定运行 `src/XIVLauncher.Core/dist/osx-arm64/XIVLauncher.Core`。源码提交和推送后，需要重新执行以上 publish 命令才能更新本地产物。

### 补丁服务器故障时临时启动

本地客户端版本与游戏服务器匹配时，可设置 `XL_SKIP_GAME_UPDATE_CHECK=1`，临时跳过国服补丁检查，继续正常账号登录。该开关只影响游戏启动，修复和仅检查更新仍会访问补丁服务器。

`Launch-Without-Patch-Check.command` 与 `Launch.command` 使用同一份 `dist/osx-arm64` 产物，并为该次进程设置跳过检查的开关。先关闭现有启动器，再双击该文件启动；使用 `Launch.command` 可恢复正常检查。

日志中的 `[TemporaryPatchBypass]` 表示本次进程跳过了补丁检查。该方式不能补齐缺失更新，也不能让旧版客户端兼容新版服务器。

## GitHub Release（Apple Silicon）

- 版本号位于 `src/XIVLauncher.Core/XIVLauncher.Core.csproj`，tag 必须与四段式版本号完全一致，例如 `1.1.2.8`。
- `.github/workflows/release-macos.yml` 仅在 `rika-ffxiv/XIVLauncher.Core` 的该类 tag 上运行，使用 `macos-14` 构建 `osx-arm64` 自包含包，并上传 `XIVLauncher.Core-osx-arm64.tar.gz` 与 `SHA256SUMS.txt`。
- `FFXIVQuickLauncher` 子模块已公开，使用 HTTPS URL，GitHub Actions 不需要额外 deploy key。
- 发布前应从 Release 归档在干净目录启动一次，并验证 R2 managed Wine/DXMT 下载、Dalamud 和副本匹配 Dock 提醒。
- 当前 managed Wine 包保持 `wine-11.0` 路径。覆盖该对象不会更新已有本地缓存；需要面向既有用户更新 Wine 时，必须新增版本目录并同步修改 `CompatibilityTools.cs`。

## 已知问题与决策记录

- **IME**：旧 XOM 5.3.1 下的 Dalamud 双重上屏与 `VK_PROCESSKEY` 快捷键问题，已在 Wine 11 + DXMT v0.72 的实际游戏启动中确认解决（2026-08-23）。
- **同步原语**：ESync 与 MSync 不可同开（本分支已改默认值）。证据与排查过程见工作区根目录 `../NOTES.md`
- **Dalamud 来源**：Soil 静态分发（`dalamud-dis.atmoomen.top`），版本随 Soil 更新；无 `SupportedGameVer` 校验
- **性能**：Rosetta 翻译税 + 跑图资源加载卡顿属固有成本；内存紧张时 macOS 压缩/换出会造成 1~2s 停顿，游戏时建议关闭浏览器等大内存应用

## 同步上游

```bash
git fetch origin && git merge origin/cn   # 主仓库
cd lib/FFXIVQuickLauncher && git fetch origin && git merge origin/CN   # 子模块（注意大写 CN）
```

合并后重点复查：`Program.cs` 默认值段、`MainPage.cs` 登录流程、子模块 Dalamud 三个文件。
