# mc-server-pack

Minecraft 联机服的客户端清单仓库。

- 游戏版本：Minecraft **26.4.1** + Fabric Loader **0.20.1**
- 服务器地址：`100.86.155.92:25565`（Tailscale 虚拟局域网内）
- `pack.json`：本仓库的唯一数据文件。记录客户端需要装的模组、材质包、光影，以及每个文件的下载地址和 SHA1 校验值。

## 目录结构

```
pack.json      本次版本的客户端清单
README.md      本说明
```

## 另一台电脑怎么连上这个仓库

需要先装 **Git for Windows**：https://git-scm.com/download/win ，安装时一路默认下一步即可。

然后在 PowerShell 里运行：

```powershell
cd $env:USERPROFILE
git clone https://github.com/hepeijie521-prog/Minecraft.git
cd mc-server-pack
```

如果直接连 GitHub 很慢或失败，把地址换成加速通道：

```powershell
git clone https://gh-proxy.com/https://github.com/hepeijie521-prog/Minecraft.git
```

不想装 Git 也可以：在 GitHub 仓库页面点绿色 **Code → Download ZIP**，解压就是同样的内容。

以后更新了清单，在仓库目录里执行 `git pull` 就能拿到最新版本。

## 清单里字段的含义

- `client.mods`：客户端要放进 `mods` 文件夹的模组
- `client.resourcepacks`：材质包，放进 `resourcepacks`
- `client.shaderpacks`：光影包，放进 `shaderpacks`
- `overrides`：需要写入的配置文件（例如 Distant Horizons 的版本依赖覆盖）
- `side`：`client` 表示只有客户端需要；以后加了内容类模组会出现 `both`（双方都要装）
- `sha1`：文件校验值，下载完用来确认文件完整
