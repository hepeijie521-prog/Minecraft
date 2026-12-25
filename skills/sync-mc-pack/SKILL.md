---
name: sync-mc-pack
description: 安装或更新朋友联机服的 Minecraft 客户端（启动器、Tailscale、模组、服务器地址），并让用户用弹窗选可选模组。用户说“装一下服务器的模组”“同步一下服务器”“连不上服务器”“进服提示缺模组”时使用。
---

# 安装 / 同步联机客户端

仓库：https://github.com/hepeijie521-prog/Minecraft （仅支持 Windows）

原则：能自己做的直接做，只有必须本人完成的步骤才请用户动手。安装软件前说一声要装什么。用简单的中文，不让用户敲命令。

## 1. 取得最新仓库
已克隆就 `git pull`。否则下载 https://github.com/hepeijie521-prog/Minecraft/archive/refs/heads/main.zip 解压到一个新的空目录（不需要装 Git）。

下面的命令都用：`powershell -NoProfile -ExecutionPolicy Bypass -File <仓库>\install.ps1 <参数>`

## 2. 检查环境
运行 `-Check`，按返回的 JSON 处理：

| 情况 | 处理 |
|---|---|
| `launcherReady` 为 false | 运行 `winget install --id Mojang.MinecraftLauncher -e`。装好后请**用户本人**打开启动器、登录微软账号，然后关掉 |
| `tailscaleInstalled` 为 false | 运行 `winget install --id Tailscale.Tailscale -e`，请用户在系统弹窗点“是” |
| `tailscaleState` 不是 `Running` | 运行 `"C:\Program Files\Tailscale\tailscale.exe" up`，把它给出的登录链接打开，请**用户本人**注册或登录 |
| `serverReachable` 为 false | 请用户打开服主发的分享链接并点接受；服主电脑和服务器也要开着。装模组不用等这一步 |
| `gameRunning` 为 true | 请用户关掉游戏和启动器 |

不要读取或索要用户的账号密码、令牌。

## 3. 让用户选可选模组（弹窗）
运行 `-List`。`required` 是进服必须的，会自动装，告诉用户即可，不用问。

用提问工具弹出**多选**框（Claude Code 是 `AskUserQuestion`，`multiSelect: true`），按 `category` 分成两个问题：“画面”和“辅助”。选项名用 `name`，说明用 `desc`。没有弹窗工具就列编号让用户回复。

- 第一次安装（`selected` 为 null）：把 `default` 为 true 的标上“推荐”。用户没独立显卡或内存不到 12 GB 时，不推荐光影和超远视距。
- 更新时：`newGroups` 为空就沿用上次选择，不再问；不为空只问新增的，再和 `selected` 合并。
- 用户主动说想改选择时，重新问全部。

## 4. 安装
运行 `-Groups "id1,id2"`（一个都不选用 `-Groups none`，沿用上次就不带参数）。
退出码 2 回到第 2 步处理启动器。下载失败重新运行即可，已下好的会跳过。

## 5. 收尾
- 请用户把游戏 ID 发给服主加白名单（在启动器里能看到）。帮他写好这句话方便转发。
- 告诉用户：启动器选“朋友服”，第一次启动会下载游戏本体；多人游戏里点“朋友服”。
- 进服报模组不匹配时，看 `%APPDATA%\.minecraft\versions\<版本>-Fabric\logs\latest.log`，对照 `pack.json`。

不要删除用户自己装的其他模组或存档。
