# 安装 / 更新联机客户端。可重复运行。
#   -Check          只检查环境，输出 JSON（给智能体用）
#   -List           只列出可选项，输出 JSON
#   -Groups "a,b"   指定可选项；也可以是 all 或 none。不指定则沿用上次，第一次用默认
#   -Ask            在窗口里询问可选项
#   -NoPcl          不安装 PCL 启动器
param(
  [string]$McDir = (Join-Path $env:APPDATA '.minecraft'),
  [string]$Groups,
  [switch]$Ask, [switch]$Check, [switch]$List, [switch]$Offline,
  [switch]$NoPcl, [switch]$NoShortcut,
  [string]$PclDir = (Join-Path $env:LOCALAPPDATA 'Programs\PCL'),
  [string]$PclDataDir = (Join-Path $env:APPDATA 'PCL')
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
if ($Check -or $List) { [Console]::OutputEncoding = $utf8 }

$serverName = '朋友服'
$serverHost = '100.86.155.92'
$serverPort = 25565
$serverAddr = "${serverHost}:$serverPort"
$manifestUrl = 'https://raw.githubusercontent.com/hepeijie521-prog/Minecraft/main/pack.json'
$kinds = 'mods', 'resourcepacks', 'shaderpacks'

$proxy = $null
$inet = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
if ($inet.ProxyEnable -eq 1 -and $inet.ProxyServer -match '^[\w\.\-]+:\d+$') { $proxy = "http://$($inet.ProxyServer)" }

function Invoke-Download([string]$url, [string]$dest) {
  $a = @('-fsSL', '--connect-timeout', '20', '--speed-limit', '1000', '--speed-time', '60', '-A', 'mc-server-pack', '-o', $dest)
  # 有系统代理先走代理；代理坏了（握手失败、端口不通）就改走直连
  if ($proxy) {
    & curl.exe @('-x', $proxy, '--max-time', '300') @a @($url)
    if ($LASTEXITCODE -eq 0) { return $true }
  }
  & curl.exe @('--retry', '3', '--max-time', '900') @a @($url)
  return ($LASTEXITCODE -eq 0)
}

function Test-Sha1([string]$path, [string]$sha1) {
  return (Test-Path -LiteralPath $path) -and ((Get-FileHash -LiteralPath $path -Algorithm SHA1).Hash -eq $sha1)
}

function Test-Sha256([string]$path, [string]$sha256) {
  return (Test-Path -LiteralPath $path) -and ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $sha256)
}

function Install-Pcl {
  $p = $pack.launchers.pcl
  if (-not $p) { return $null }
  $exePath = Join-Path $PclDir $p.exe
  if (Test-Sha256 $exePath $p.exeSha256) {
    Write-Host "  已有  PCL $($p.version)"
  } else {
    New-Item -ItemType Directory -Force -Path $PclDir | Out-Null
    $zip = Join-Path $env:TEMP ("pcl-" + [guid]::NewGuid().ToString('N') + '.zip')
    $ok = $false
    foreach ($u in @($p.mirror, $p.url)) {
      if ($u -and (Invoke-Download $u $zip) -and (Test-Sha256 $zip $p.sha256)) { $ok = $true; break }
    }
    if (-not $ok) { Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue; throw '下载 PCL 失败。请检查网络后重新运行。' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
      $entry = @($z.Entries | Where-Object { $_.FullName -eq $p.exe })[0]
      if (-not $entry) { throw 'PCL 压缩包里没有找到启动器程序。' }
      $new = "$exePath.new"
      [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $new, $true)
    } finally { $z.Dispose(); Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue }
    if (-not (Test-Sha256 $new $p.exeSha256)) { Remove-Item -LiteralPath $new -Force; throw 'PCL 校验失败，文件可能被篡改或不完整。' }
    Move-Item -LiteralPath $new -Destination $exePath -Force
    Write-Host "  下载  PCL $($p.version)"
  }
  if (-not $NoShortcut) {
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Plain Craft Launcher 2.lnk'
    $ws = New-Object -ComObject WScript.Shell
    $s = $ws.CreateShortcut($lnk)
    $s.TargetPath = $exePath; $s.WorkingDirectory = $PclDir; $s.IconLocation = "$exePath,0"
    $s.Save()
  }
  # 让 PCL 打开时就用这个游戏目录，并默认选中本服的版本
  New-Item -ItemType Directory -Force -Path $PclDataDir | Out-Null
  $setup = Join-Path $PclDataDir 'Setup.ini'
  if (-not (Test-Path -LiteralPath $setup)) { [IO.File]::WriteAllText($setup, "LaunchFolderSelect:$McDir\`r`n", $utf8) }
  $ini = Join-Path $McDir 'PCL.ini'
  $lines = @(); if (Test-Path -LiteralPath $ini) { $lines = @(Get-Content -LiteralPath $ini -Encoding UTF8 | Where-Object { $_ -notlike 'Version:*' }) }
  [IO.File]::WriteAllLines($ini, [string[]]($lines + "Version:$id"), $utf8)
  return $exePath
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

# 清单：优先取仓库最新版，取不到就用本地的
$manifestPath = Join-Path $PSScriptRoot 'pack.json'
if (-not $Offline) {
  $tmp = Join-Path $env:TEMP ("pack-" + [guid]::NewGuid().ToString('N') + '.json')
  if (Invoke-Download $manifestUrl $tmp) { $manifestPath = $tmp }
}
$pack = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($pack.schema -gt 2) { throw '清单格式更新了，请重新下载整个仓库再运行。' }
$mc = $pack.minecraft
$id = "$mc-Fabric"
$inst = Join-Path $McDir "versions\$id"
$stateFile = Join-Path $inst 'pack-state.json'
$state = $null
if (Test-Path $stateFile) { $state = Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json }
$allGroups = @($pack.groups | ForEach-Object { $_.id })
$saved = $null
if ($state) {
  if ($state.PSObject.Properties.Name -contains 'groups') { $saved = @($state.groups) } else { $saved = $allGroups }
}
$newGroups = @()
if ($state -and ($state.PSObject.Properties.Name -contains 'knownGroups')) { $newGroups = @($allGroups | Where-Object { @($state.knownGroups) -notcontains $_ }) }

if ($List) {
  [pscustomobject]@{ version = $pack.version; minecraft = $mc; required = @($pack.client.mods | Where-Object { $_.group -eq 'core' } | ForEach-Object { $_.note }); groups = $pack.groups; selected = $saved; newGroups = $newGroups } | ConvertTo-Json -Depth 5
  exit 0
}

if ($Check) {
  $ts = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
  $tsState = $null
  if (Test-Path $ts) { try { $tsState = (& $ts status --json | Out-String | ConvertFrom-Json).BackendState } catch {} }
  $reach = $false
  $c = New-Object Net.Sockets.TcpClient
  try { $reach = $c.ConnectAsync($serverHost, $serverPort).Wait(4000) } catch {} finally { $c.Close() }
  [pscustomobject]@{
    packVersion      = $pack.version
    installedVersion = $(if ($state) { $state.version } else { $null })
    launcherReady    = (Test-Path (Join-Path $McDir 'launcher_profiles.json'))
    vanillaInstalled = (Test-Path (Join-Path $McDir "versions\$mc\$mc.jar"))
    gameRunning      = [bool](Get-Process javaw, Minecraft, MinecraftLauncher, 'Plain Craft Launcher 2' -ErrorAction SilentlyContinue)
    pclInstalled     = [bool]($pack.launchers.pcl -and (Test-Path -LiteralPath (Join-Path $PclDir $pack.launchers.pcl.exe)))
    tailscaleInstalled = (Test-Path $ts)
    tailscaleState   = $tsState
    serverReachable  = $reach
    selected         = $saved
    newGroups        = $newGroups
  } | ConvertTo-Json
  exit 0
}

Write-Host "清单版本 $($pack.version)，Minecraft $mc"
if (-not (Test-Path (Join-Path $McDir 'launcher_profiles.json'))) {
  Write-Host '还没有找到官方启动器的数据。请先安装官方启动器，打开并登录一次，关掉后再运行。' -ForegroundColor Yellow
  exit 2
}

# 决定装哪些可选项
$selected = $saved
if ($null -eq $selected) { $selected = @($pack.groups | Where-Object { $_.default } | ForEach-Object { $_.id }) }
if ($Groups) {
  if ($Groups -eq 'all') { $selected = $allGroups }
  elseif ($Groups -eq 'none') { $selected = @() }
  else {
    $selected = @($Groups.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $bad = @($selected | Where-Object { $allGroups -notcontains $_ })
    if ($bad) { throw "没有这个可选项: $($bad -join ', ')" }
  }
} elseif ($Ask) {
  Write-Host ''
  Write-Host '可选项（带 * 的是当前选择）：'
  $i = 0
  foreach ($g in $pack.groups) { $i++; $m = if ($selected -contains $g.id) { '*' } else { ' ' }; Write-Host " $m $i. $($g.name) - $($g.desc)" }
  $ans = Read-Host '直接回车保持 * 项；或输入序号，如 1,2,5；输入 0 表示都不要'
  if ($ans.Trim() -eq '0') { $selected = @() }
  elseif ($ans.Trim()) { $selected = @($ans -split '[,，\s]+' | Where-Object { $_ -match '^\d+$' -and [int]$_ -ge 1 -and [int]$_ -le $allGroups.Count } | ForEach-Object { $allGroups[[int]$_ - 1] }) }
}
foreach ($g in $pack.groups) {
  if ($selected -contains $g.id) {
    foreach ($r in @($g.requires)) { if ($r -and ($selected -notcontains $r)) { $selected = @($selected) + $r; Write-Host "「$($g.name)」需要 $r，已一起选上" } }
  }
}
$selected = @($selected)
Write-Host "可选项: $(if ($selected) { $selected -join ', ' } else { '无' })"

foreach ($d in $kinds + 'config', 'PCL', 'pack-backup') { New-Item -ItemType Directory -Force -Path (Join-Path $inst $d) | Out-Null }

# Fabric 加载器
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

# 模组、材质、光影
$installed = @()
foreach ($kind in $kinds) {
  Write-Host "安装 $kind..."
  foreach ($f in $pack.client.$kind) {
    if ($f.group -ne 'core' -and $selected -notcontains $f.group) { continue }
    if (-not $f.url.StartsWith('https://cdn.modrinth.com/')) { throw "清单里有非 Modrinth 地址: $($f.url)" }
    $leaf = Split-Path $f.file -Leaf
    Install-File $f.url (Join-Path $inst "$kind\$leaf") $f.sha1
    $installed += "$kind/$leaf"
  }
}
# 上次由本脚本装、这次不需要的挪到备份；自己另外装的不动
$old = @()
if ($state) {
  if ($state.PSObject.Properties.Name -contains 'files') { $old = @($state.files) } else { $old = @($state.mods | ForEach-Object { "mods/$_" }) }
}
foreach ($rel in $old) {
  if ($rel -and ($installed -notcontains $rel)) {
    $parts = $rel.Split('/')
    if ($kinds -notcontains $parts[0]) { continue }
    $p = Join-Path $inst "$($parts[0])\$(Split-Path $parts[-1] -Leaf)"
    if (Test-Path -LiteralPath $p) { Move-Item -LiteralPath $p -Destination (Join-Path $inst 'pack-backup') -Force; Write-Host "  移除  $($parts[-1])" }
  }
}
[IO.File]::WriteAllText($stateFile, (@{ version = $pack.version; groups = $selected; knownGroups = $allGroups; files = $installed } | ConvertTo-Json), $utf8)

# 默认设置（不覆盖自己改过的）
$rps = @($installed | Where-Object { $_ -like 'resourcepacks/*' } | ForEach-Object { '"file/' + $_.Split('/')[1] + '"' })
$opt = Join-Path $inst 'options.txt'
if (-not (Test-Path $opt)) {
  [IO.File]::WriteAllText($opt, "version:5141`nlang:zh_cn`nresourcePacks:[$((@('"vanilla"') + $rps) -join ',')]`n", $utf8)
} else {
  # 新装上的材质包自动启用
  $lines = @([IO.File]::ReadAllLines($opt, $utf8))
  for ($n = 0; $n -lt $lines.Count; $n++) {
    if ($lines[$n] -like 'resourcePacks:[[]*') {
      foreach ($rp in $rps) {
        $isNew = $old -notcontains ('resourcepacks/' + $rp.Substring(6).TrimEnd('"'))
        if ($isNew -and -not $lines[$n].Contains($rp)) { $lines[$n] = ($lines[$n].TrimEnd(']') + ",$rp]").Replace('[,', '[') }
      }
    }
  }
  [IO.File]::WriteAllLines($opt, [string[]]$lines, $utf8)
}
$shader = @($pack.client.shaderpacks)[0].file
$iris = Join-Path $inst 'config\iris.properties'
if ($selected -contains 'shaders' -and -not (Test-Path $iris)) { [IO.File]::WriteAllText($iris, "enableShaders=false`nshaderPack=$shader`n", $utf8) }
# 关掉超远视距模组的静默自动更新（网速慢时会让游戏卡死闪退）
if ($selected -contains 'horizons') {
  $dh = Join-Path $inst 'config\DistantHorizons.toml'
  if (-not (Test-Path $dh)) {
    [IO.File]::WriteAllText($dh, "_version = 6`n`n[client]`n`t[client.advanced]`n`t`t[client.advanced.autoUpdater]`n`t`t`tenableSilentUpdates = false`n", $utf8)
  } else {
    $t = [IO.File]::ReadAllText($dh)
    [IO.File]::WriteAllText($dh, ($t -replace 'enableSilentUpdates\s*=\s*true', 'enableSilentUpdates = false'), $utf8)
  }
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

# 官方启动器里加一个配置
$lp = Join-Path $McDir 'launcher_profiles.json'
Copy-Item -LiteralPath $lp -Destination "$lp.bak" -Force
$j = Get-Content -LiteralPath $lp -Raw -Encoding UTF8 | ConvertFrom-Json
$ram = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB
$xmx = if ($ram -ge 12) { '-Xmx4G' } else { '-Xmx3G' }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.000Z')
$entry = [pscustomobject]@{ name = $serverName; type = 'custom'; icon = 'Grass'; created = $stamp; lastUsed = $stamp; lastVersionId = $id; gameDir = $inst; javaArgs = $xmx }
$j.profiles | Add-Member -NotePropertyName 'mc-server-pack' -NotePropertyValue $entry -Force
[IO.File]::WriteAllText($lp, ($j | ConvertTo-Json -Depth 20), $utf8)

# PCL 启动器
$pclExe = $null
if (-not $NoPcl -and $pack.launchers.pcl) {
  Write-Host '安装 PCL 启动器...'
  $pclExe = Install-Pcl
}

Write-Host ''
Write-Host "安装完成。启动方式（任选其一）：" -ForegroundColor Green
if ($pclExe) { Write-Host "  · PCL：双击桌面的 Plain Craft Launcher 2，用微软账号登录后选「$id」启动" }
Write-Host "  · 官方启动器：选「$serverName」启动"
Write-Host '第一次启动会自动下载游戏本体（约几十到几百 MB），需要等一会。'
Write-Host "多人游戏里已经有服务器「$serverName」($serverAddr)。连接前请打开 Tailscale。"
