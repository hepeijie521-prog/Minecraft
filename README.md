# 朋友服客户端

- 游戏版本：Minecraft **26.4.1** + Fabric Loader **0.20.1**
- 服务器地址：`100.86.155.92:25565`（需要 Tailscale）
- 需要：Windows 电脑、正版 Java 版账号

## 方法一：交给智能体（推荐）

把这句话发给你的智能体：

> 读一下 https://github.com/hepeijie521-prog/Minecraft 里的 skills/sync-mc-pack/SKILL.md，帮我装好客户端。

你只需要自己做这几件事：

1. 弹出系统授权框时点“是”
2. 登录微软账号（官方启动器、PCL 各登录一次）
3. 注册/登录 Tailscale，点服主发的分享链接接受
4. 在弹窗里勾选想要的可选模组
5. 把游戏 ID 发给服主

脚本会自动装好 **PCL 2.99.2.0**（官方发布包，带校验），桌面上会出现 **Plain Craft Launcher 2** 快捷方式，已经设好游戏目录和版本。

## 方法二：自己装

1. 安装官方启动器，打开并登录一次，然后关掉（PCL 新版不能下载游戏本体，第一次要靠官方启动器装原版 26.4.1）。
2. 本页点绿色 **Code → Download ZIP**，解压，双击 **`一键安装.bat`**，按提示选可选项。弹出“已保护你的电脑”时点“更多信息 → 仍要运行”。
3. 装 Tailscale（https://tailscale.com/download ），登录后点服主发的分享链接。
4. 把游戏 ID 发给服主。
5. 打开桌面上的 **Plain Craft Launcher 2**，用微软账号登录，选 **26.4.1-Fabric** 启动 → 多人游戏 → 朋友服。（也可以用官方启动器选 **朋友服**。）

## 模组清单

**必装（进服需要）**：Fabric API、农夫乐事（Farmer's Delight Refabricated）、生态（Ecologics）、武器（Balkon's WeaponMod、Weapons Expanded 及前置库）

**可选**

| 选项 | 包含 | 默认 |
|---|---|---|
| 钠（提升帧数） | Sodium | 装 |
| 光影 | Iris + Complementary / BSL / Photon（游戏里按 K 开启） | 装 |
| 动物动画 | Fresh Animations + EMF + ETF | 装 |
| 超远视距 | Distant Horizons | 不装 |
| 一键整理背包 | Inventory Profiles Next 及前置 | 装 |
| 方块生物信息 | Jade | 装 |
| 小地图和世界地图 | Xaero's Minimap / World Map | 装 |

## 更新

服主说更新了：让智能体“同步一下服务器”，或重新下载 ZIP 后双击 `一键安装.bat`。会沿用上次的选择，只下载变化的文件。版本记录见 `CHANGELOG.md`。
