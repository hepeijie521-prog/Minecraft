---
name: sync-mc-pack
description: 安装或更新朋友联机服的 Minecraft 客户端（模组、材质、光影、服务器地址）。用户说“装一下服务器的模组”“同步一下服务器”“进服提示缺模组”时使用。
---

# 同步联机客户端

仓库：https://github.com/hepeijie521-prog/Minecraft

1. 取得最新仓库：已克隆就 `git pull`，否则 `git clone` 到一个新的空目录。
2. 请用户先关闭 Minecraft 和启动器。
3. 运行 `powershell -NoProfile -ExecutionPolicy Bypass -File <仓库目录>\install.ps1`。
   - 退出码 2：用户还没装原版游戏，请他们用官方启动器把提示的版本启动一次再重试。
   - 下载失败：重新运行即可，已下好的文件会跳过。
4. 检查 Tailscale 是否已安装并连接。没有的话引导用户到 https://tailscale.com/download 安装，登录并接受服主发的分享链接。登录和接受邀请要用户本人操作。
5. 提醒用户把自己的游戏 ID 发给服主加白名单。

不要删除用户自己装的其他模组或存档。进服报模组不匹配时，看 `versions\<版本>-Fabric\logs\latest.log`，对照 `pack.json` 检查。
