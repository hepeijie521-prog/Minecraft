# 更新日志

## 0.1.0 — 2026-12-25

第一版客户端清单（对应测试服：Minecraft 26.4.1 + Fabric 0.20.1，服务端暂无模组）。

- 模组：Fabric API、Sodium、Iris、EMF、ETF、Distant Horizons
- 材质包：Fresh Animations
- 光影：Complementary Reimagined（默认）、BSL、Photon
- 配置覆盖：Distant Horizons 的 Fabric 依赖覆盖文件

### 怎么管理版本
- 每次清单变化提交一次，提交信息写清楚改了什么
- `pack.json` 里的 `version` 与 git 标签保持一致（如 `v0.1.0`）
- 朋友那边 `git pull` 就能拿到最新清单

## 0.2.0 — 2026-12-25

新增冒险探索、烹饪、领地保护和客户端便利模组。

### 双方都装（服务端 + 客户端）
- Farmer's Delight Refabricated 26.4-3.6.32（农夫乐事：作物、厨具、料理）
- Ecologics 2.8.2-NeoFab（生态：小动物、食物、方块）

### 仅服务端
- Terralith 3.0.0+26.4（大量新生物群系和地形，只影响新生成区块）
- Lithostitched 2.0.9（Terralith 前置）
- Structory 1.3.18+26.4（小型遗迹和塔楼结构）
- Universal Graves 3.14.1（墓碑，死亡后保留物品）
- Polymer 0.19.1（墓碑前置）

### 仅客户端
- Inventory Profiles Next 2.3.9 + libIPN 6.10.0 + Fabric Language Kotlin 1.14.4（一键整理背包和箱子）
- Jade 26.4.3（准星方块/生物信息）
- Xaero's Minimap 26.6.4 + Xaero's World Map 1.47.5（小地图和世界地图）

### 其他
- Distant Horizons 更新为 3.5.0-26.4.1（原生支持 26.4.1），移除旧版的依赖覆盖配置

## 0.2.1 — 2026-12-25

- 新增一键安装/更新脚本（`一键安装.bat`、`install.ps1`）和智能体说明 `skills/sync-mc-pack`
- README 改为朋友安装步骤，修正克隆目录名
- 模组列表与 0.2.0 相同

## 0.3.0 — 2026-12-25

- 模组分为必装（Fabric API、农夫乐事、生态）和 7 组可选项，清单格式升为 schema 2（`groups` 字段）
- `install.ps1` 新增 `-Check`、`-List`、`-Groups`、`-Ask`；记住上次选择，取消的模组移到 `pack-backup`
- 不再要求先手动启动一次原版游戏（改由启动器首次启动时自动下载）
- 同步 skill：智能体代装启动器和 Tailscale，弹窗选择可选模组
- 模组版本与 0.2.0 相同

## 0.4.0 — 2026-12-25

**必须同步后才能进服。**

- 新增必装（双方都装）：Balkon's WeaponMod 1.26.1（长矛、戟、火枪等）、Weapons Expanded 2.1.4.1
- 前置库：Architectury 23.3.6、Cloth Config 26.4.173

## 0.5.0 — 2026-12-26

- 清单新增 `launchers.pcl`：PCL 2.99.2.0 官方发布包，固定到 Meloong-Git/PCL 提交 `7076393d`，带 zip 和 exe 的 SHA256
- `install.ps1` 自动下载、校验、安装 PCL 到 `%LOCALAPPDATA%\Programs\PCL`，建桌面快捷方式，写 PCL 配置默认选中本服版本；`-NoPcl` 可跳过
- 下载在系统代理不可用时自动改走直连；`-Check` 增加 `pclInstalled`
- skill 和 README 补充 PCL 安装与登录说明
