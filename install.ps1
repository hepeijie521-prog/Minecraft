# 一键安装 / 更新联机客户端。可重复运行。
param([string]$McDir = (Join-Path $env:APPDATA '.minecraft'), [switch]$Offline)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$serverName = '朋友服'
$serverAddr = '100.86.155.92:25565'
$manifestUrl = 'https://raw.githubusercontent.com/hepeijie521-prog/Minecraft/main/pack.json'

$proxy = $null
$inet = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
if ($inet.ProxyEnable -eq 1 -and $inet.ProxyServer -match '^[\w\.\-]+:\d+$') { $proxy = "http://$($inet.ProxyServer)" }

function Invoke-Download([string]$url, [string]$dest) {
  $a = @('-fsSL', '--retry', '3', '--connect-timeout', '20', '--speed-limit', '1000', '--speed-time', '60', '-A', 'mc-server-pack', '-o', $dest, $url)
  if ($proxy) { $a = @('-x', $proxy) + $a }
  & curl.exe @a
  return ($LASTEXITCODE -eq 0)
}

function Test-Sha1([string]$path, [string]$sha1) {
  return (Test-Path -LiteralPath $path) -and ((Get-FileHash -LiteralPath $path -Algorithm SHA1).Hash -eq $sha1)
}

function Install-File([string]$url, [string]$dest, [string]$sha1) {
  $name = Split-Path $dest -Leaf
  if (Test-Sha1 $dest $sha1) { Write-Host "  已有  $name"; return }
  $part = "$dest.part"
  foreach ($try in 1..3) {
    if ((Invoke-Download $url $part) -and (Test-Sha1 $part $sha1)) {
      Move-Item -LiteralPath $part -Destination $dest -Force
      Write-Host "  下载  $name"
      return
    }
    Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
  }
  throw "下载失败: $name。请检查网络或打开代理后，再运行一次。"
}

# 1. 清单：优先取仓库最新版，取不到就用压缩包里自带的
$manifestPath = Join-Path $PSScriptRoot 'pack.json'
if (-not $Offline) {
  $tmp = Join-Path $env:TEMP ("pack-" + [guid]::NewGuid().ToString('N') + '.json')
  if (Invoke-Download $manifestUrl $tmp) { $manifestPath = $tmp } else { Write-Host '取不到最新清单，使用本地 pack.json' }
}
$pack = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$mc = $pack.minecraft
$id = "$mc-Fabric"
Write-Host "清单版本 $($pack.version)，Minecraft $mc"

if (-not (Test-Path (Join-Path $McDir "versions\$mc\$mc.json"))) {
  Write-Host ''
  Write-Host "还没有安装原版 $mc。请先打开官方启动器，把 $mc 启动一次（进到主菜单即可），关掉后再运行本脚本。" -ForegroundColor Yellow
  exit 2
}

$inst = Join-Path $McDir "versions\$id"
foreach ($d in 'mods', 'resourcepacks', 'shaderpacks', 'config', 'PCL', 'mods-backup') {
  New-Item -ItemType Directory -Force -Path (Join-Path $inst $d) | Out-Null
}

# 2. Fabric 加载器
Write-Host '安装 Fabric...'
$profileTmp = Join-Path $env:TEMP ("fabric-" + [guid]::NewGuid().ToString('N') + '.json')
if (-not (Invoke-Download "https://meta.fabricmc.net/v2/versions/loader/$mc/$($pack.fabricLoader)/profile/json" $profileTmp)) { throw '取不到 Fabric 信息，请检查网络。' }
$fp = Get-Content -LiteralPath $profileTmp -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($lib in $fp.libraries) {
  $p = $lib.name.Split(':')
  $rel = "$($p[0].Replace('.','/'))/$($p[1])/$($p[2])/$($p[1])-$($p[2]).jar"
  $dest = Join-Path $McDir ('libraries\' + $rel.Replace('/', '\'))
  New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
  $sha = $lib.sha1
  if (-not $sha) {
    $shaTmp = "$profileTmp.sha1"
    if (-not (Invoke-Download "$($lib.url)$rel.sha1" $shaTmp)) { throw "取不到校验值: $($lib.name)" }
    $sha = (Get-Content -LiteralPath $shaTmp -Raw).Trim()
  }
  Install-File ($lib.url + $rel) $dest $sha
}
$fp.id = $id
[IO.File]::WriteAllText((Join-Path $inst "$id.json"), ($fp | ConvertTo-Json -Depth 20), $utf8)

# 3. 模组、材质、光影
$stateFile = Join-Path $inst 'pack-state.json'
$old = @()
if (Test-Path $stateFile) { $old = @((Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json).mods) }
foreach ($kind in 'mods', 'resourcepacks', 'shaderpacks') {
  Write-Host "安装 $kind..."
  foreach ($f in $pack.client.$kind) {
    if (-not $f.url.StartsWith('https://cdn.modrinth.com/')) { throw "清单里有非 Modrinth 地址: $($f.url)" }
    Install-File $f.url (Join-Path $inst "$kind\$(Split-Path $f.file -Leaf)") $f.sha1
  }
}
# 上次由本脚本装、这次清单里没有的模组挪到备份；自己另外装的不动
$now = @($pack.client.mods | ForEach-Object { $_.file })
foreach ($name in $old) {
  if ($name -and ($now -notcontains $name)) {
    $p = Join-Path $inst "mods\$(Split-Path $name -Leaf)"
    if (Test-Path -LiteralPath $p) { Move-Item -LiteralPath $p -Destination (Join-Path $inst 'mods-backup') -Force; Write-Host "  移除旧版 $name" }
  }
}
[IO.File]::WriteAllText($stateFile, (@{ version = $pack.version; mods = $now } | ConvertTo-Json), $utf8)

# 4. 默认设置（只在没有时写入，不覆盖自己改过的）
$opt = Join-Path $inst 'options.txt'
if (-not (Test-Path $opt)) {
  $rp = ($pack.client.resourcepacks | ForEach-Object { '"file/' + $_.file + '"' }) -join ','
  [IO.File]::WriteAllText($opt, "version:5141`nlang:zh_cn`nresourcePacks:[`"vanilla`",$rp]`n", $utf8)
}
$iris = Join-Path $inst 'config\iris.properties'
if (-not (Test-Path $iris)) { [IO.File]::WriteAllText($iris, "enableShaders=false`nshaderPack=$($pack.client.shaderpacks[0].file)`n", $utf8) }
# 关掉 Distant Horizons 的静默自动更新（网速慢时会让游戏卡死闪退）
$dh = Join-Path $inst 'config\DistantHorizons.toml'
if (-not (Test-Path $dh)) {
  [IO.File]::WriteAllText($dh, "_version = 6`n`n[client]`n`t[client.advanced]`n`t`t[client.advanced.autoUpdater]`n`t`t`tenableSilentUpdates = false`n", $utf8)
} else {
  $t = [IO.File]::ReadAllText($dh)
  [IO.File]::WriteAllText($dh, ($t -replace 'enableSilentUpdates\s*=\s*true', 'enableSilentUpdates = false'), $utf8)
}

# 服务器列表 servers.dat（NBT 格式）
$sd = Join-Path $inst 'servers.dat'
if (-not (Test-Path $sd)) {
  $ms = New-Object IO.MemoryStream
  function Add-Bytes([byte[]]$b) { $ms.Write($b, 0, $b.Length) }
  function Add-Str([string]$s) { $b = $utf8.GetBytes($s); Add-Bytes ([byte[]]@(($b.Length -shr 8), ($b.Length -band 255))); Add-Bytes $b }
  Add-Bytes ([byte[]]@(10, 0, 0, 9)); Add-Str 'servers'; Add-Bytes ([byte[]]@(10, 0, 0, 0, 1))
  Add-Bytes ([byte[]]@(8)); Add-Str 'name'; Add-Str $serverName
  Add-Bytes ([byte[]]@(8)); Add-Str 'ip'; Add-Str $serverAddr
  Add-Bytes ([byte[]]@(0, 0))
  [IO.File]::WriteAllBytes($sd, $ms.ToArray())
}

# PCL：开启版本隔离
$pclIni = Join-Path $inst 'PCL\Setup.ini'
if (-not (Test-Path $pclIni)) { [IO.File]::WriteAllText($pclIni, "VersionArgumentIndieV2:True`r`nVersionArgumentIndie:1`r`n", $utf8) }

# 5. 官方启动器里加一个配置
$lp = Join-Path $McDir 'launcher_profiles.json'
if (Test-Path $lp) {
  Copy-Item -LiteralPath $lp -Destination "$lp.bak" -Force
  $j = Get-Content -LiteralPath $lp -Raw -Encoding UTF8 | ConvertFrom-Json
  $ram = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB
  $xmx = if ($ram -ge 12) { '-Xmx4G' } else { '-Xmx3G' }
  $stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.000Z')
  $entry = [pscustomobject]@{ name = $serverName; type = 'custom'; icon = 'Grass'; created = $stamp; lastUsed = $stamp; lastVersionId = $id; gameDir = $inst; javaArgs = $xmx }
  $j.profiles | Add-Member -NotePropertyName 'mc-server-pack' -NotePropertyValue $entry -Force
  [IO.File]::WriteAllText($lp, ($j | ConvertTo-Json -Depth 20), $utf8)
}

Write-Host ''
Write-Host "安装完成。打开官方启动器选「$serverName」，或在 PCL 里选「$id」启动。" -ForegroundColor Green
Write-Host "多人游戏里已经有服务器「$serverName」($serverAddr)。连接前请打开 Tailscale。"
