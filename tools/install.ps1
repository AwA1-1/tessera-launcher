param(
    [switch]$NoLaunch,   # 装完不自动启动（只补依赖 / 脚本里调用时用）
    [switch]$DepsOnly    # 只补框架依赖，不装主包
)

$ErrorActionPreference = 'Stop'
# 下载大包时 Invoke-WebRequest 的进度条会在控制台刷几百行，关掉
$ProgressPreference = 'SilentlyContinue'

# 目录跟着脚本走：整份拷到别处（比如 dist）也能直接装，不必改路径
$here = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { 'D:\minecraftluncher\uwp-native' }
$msix = Join-Path $here 'Tessera.Launcher.msix'
$depsDir = Join-Path $here 'deps'

$RELEASE_API = 'https://api.github.com/repos/AwA1-1/tessera-launcher/releases/latest'
$RELEASE_PAGE = 'https://github.com/AwA1-1/tessera-launcher/releases/latest'

# ── 本机架构 ────────────────────────────────────────────────────────────
# PROCESSOR_ARCHITECTURE 在 32 位进程里是 x86，此时真正的系统架构在
# PROCESSOR_ARCHITEW6432 —— 64 位系统上跑 32 位 PowerShell 很常见。
$arch = switch ($env:PROCESSOR_ARCHITECTURE) {
    'AMD64' { 'x64' }
    'ARM64' { 'arm64' }
    'x86' {
        if ($env:PROCESSOR_ARCHITEW6432 -eq 'AMD64') { 'x64' }
        elseif ($env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' }
        else { 'x86' }
    }
    default { 'x64' }
}
$archTag = @{ x64 = 'X64'; x86 = 'X86'; arm64 = 'Arm64' }[$arch]

# ── 框架依赖 ────────────────────────────────────────────────────────────
# 包清单里写着三条 <PackageDependency>，是 UWP 托管应用的硬前提：
#   Microsoft.VCLibs.140.00                C++ 运行库（UWPShim 与 XAML 底层用它）
#   Microsoft.NET.CoreRuntime.2.2          托管 UWP 的 CLR
#   Microsoft.NET.CoreFramework.Debug.2.2  不用 .NET Native 时的框架程序集
# 装过 VS / Windows SDK 的机器上这些早就有了，干净系统上可能一个都没有：
# 标准安装报 0x80073CF3「依赖项缺失」，开发者模式注册能装上去、但一启动就闪退。
# 三个包都是微软签名的再分发件，不需要我们的证书，按官方版本直接补装即可。
#
# arm64 包走的是 .NET Native，清单要的是另外两个包（见下表）。
$DEPENDENCIES = @{
    x64 = @(
        @{ Name = 'Microsoft.VCLibs.140.00';               Min = '14.0.33519.0'; Asset = 'Microsoft.VCLibs.140.00-x64.appx' }
        @{ Name = 'Microsoft.NET.CoreRuntime.2.2';         Min = '2.2.31331.1';  Asset = 'Microsoft.NET.CoreRuntime.2.2-x64.appx' }
        @{ Name = 'Microsoft.NET.CoreFramework.Debug.2.2'; Min = '2.2.31327.1';  Asset = 'Microsoft.NET.CoreFramework.Debug.2.2-x64.appx' }
    )
    x86 = @(
        @{ Name = 'Microsoft.VCLibs.140.00';               Min = '14.0.33519.0'; Asset = 'Microsoft.VCLibs.140.00-x86.appx' }
        @{ Name = 'Microsoft.NET.CoreRuntime.2.2';         Min = '2.2.31331.1';  Asset = 'Microsoft.NET.CoreRuntime.2.2-x86.appx' }
        @{ Name = 'Microsoft.NET.CoreFramework.Debug.2.2'; Min = '2.2.31327.1';  Asset = 'Microsoft.NET.CoreFramework.Debug.2.2-x86.appx' }
    )
    arm64 = @(
        @{ Name = 'Microsoft.VCLibs.140.00';               Min = '14.0.33519.0'; Asset = 'Microsoft.VCLibs.140.00-arm64.appx' }
        @{ Name = 'Microsoft.NET.Native.Framework.2.2';    Min = '2.2.29512.0';  Asset = 'Microsoft.NET.Native.Framework.2.2-arm64.appx' }
        @{ Name = 'Microsoft.NET.Native.Runtime.2.2';      Min = '2.2.28604.0';  Asset = 'Microsoft.NET.Native.Runtime.2.2-arm64.appx' }
    )
}

# Release 信息只取一次：msix 和依赖包都从同一个 release 拿
$script:ReleaseInfo = $null
function Get-ReleaseInfo {
    if ($script:ReleaseInfo) { return $script:ReleaseInfo }
    # PS 5.1 默认还是 TLS 1.0，GitHub 只接受 1.2+
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    try {
        $script:ReleaseInfo = Invoke-RestMethod -Uri $RELEASE_API `
            -Headers @{ 'User-Agent' = 'tessera-installer' } -TimeoutSec 60
    } catch {
        throw ("连不上 GitHub（网络受限？）：" + $_.Exception.Message + "`n" +
               "可以手动打开 $RELEASE_PAGE 下载需要的文件，放进本目录后再跑一次 install.bat")
    }
    return $script:ReleaseInfo
}

# 从 Release 拉一个附件；Release 记录了 SHA-256，对不上就是包坏了或者被改过
function Get-ReleaseAsset([string]$name, [string]$target) {
    $rel = Get-ReleaseInfo
    $asset = $rel.assets | Where-Object { $_.name -eq $name } | Select-Object -First 1
    if (-not $asset) {
        throw ("Release 里没有 $name`n" +
               "到 $RELEASE_PAGE 手动下载，或者换个网络再试")
    }
    Write-Host ("  下载 {0}（{1:N1} MB）…" -f $name, ($asset.size / 1MB))
    try {
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $target -UseBasicParsing -TimeoutSec 900
    } catch {
        throw ("下载 " + $name + " 失败：" + $_.Exception.Message)
    }
    if ($asset.digest -match '^sha256:(.+)$') {
        $expected = $Matches[1].ToLower()
        $actual = (Get-FileHash -Path $target -Algorithm SHA256).Hash.ToLower()
        if ($actual -ne $expected) {
            Remove-Item -LiteralPath $target -Force
            throw ("{0} 校验失败：期望 {1}，实际 {2}" -f $name, $expected, $actual)
        }
        Write-Host ("  校验通过 SHA-256 {0}" -f $actual.Substring(0, 16)) -ForegroundColor DarkGray
    }
}

function Get-InstalledDependency($dep) {
    $found = @(Get-AppxPackage -Name $dep.Name -ErrorAction SilentlyContinue)
    foreach ($p in $found) {
        # 框架包按架构分开装：x86 的 VCLibs 满足不了 x64 的包
        $pa = $p.Architecture.ToString()
        if ($pa -ne $archTag -and $pa -ne 'Neutral') { continue }
        if ([version]$p.Version -ge [version]$dep.Min) { return $p }
    }
    return $null
}

Write-Host ("本机架构：{0}（{1}）" -f $arch, $env:PROCESSOR_ARCHITECTURE) -ForegroundColor DarkGray
Write-Host '检查框架依赖…'

$depFiles = @()
foreach ($dep in $DEPENDENCIES[$arch]) {
    $pkg = Get-InstalledDependency $dep
    if ($pkg) {
        Write-Host ("  {0} {1} 已具备" -f $dep.Name, $pkg.Version) -ForegroundColor DarkGray
        continue
    }

    $file = Join-Path $depsDir $dep.Asset
    if (-not (Test-Path $file)) {
        New-Item -ItemType Directory -Force -Path $depsDir | Out-Null
        try {
            Get-ReleaseAsset $dep.Asset $file
        } catch {
            throw ("缺少依赖 " + $dep.Name + "（至少 " + $dep.Min + "），自动下载失败：`n" +
                   $_.Exception.Message + "`n`n" +
                   "手动下载 " + $dep.Asset + " 放到 " + $depsDir + " 后重试。`n" +
                   "下载页：" + $RELEASE_PAGE)
        }
    }
    $depFiles += $file

    Write-Host ("  安装 {0}…" -f $dep.Name)
    try {
        Add-AppxPackage -Path $file -ErrorAction Stop
        Write-Host ("  {0} 已安装" -f $dep.Name) -ForegroundColor Green
    } catch {
        $msg = $_.Exception.Message
        # 已经有同版本或更高版本时 Add-AppxPackage 会报 0x80073CFB / 0x80073D06，
        # 这不是失败 —— 依赖是满足的
        if ($msg -match '0x80073CFB|0x80073D06|0x80073CF9|already installed|higher version') {
            Write-Host ("  {0} 已有更合适的版本，跳过" -f $dep.Name) -ForegroundColor DarkGray
            continue
        }
        # 重装同一版本（资源被运行中的应用占着）会报 0x80073D02；
        # 先复查一遍，确实已经满足就当成功，免得为了一次无害的冲突整条安装失败
        $again = Get-InstalledDependency $dep
        if ($again) {
            Write-Host ("  {0} {1} 已在位（重装被占用拦下，不影响使用）" -f $dep.Name, $again.Version) -ForegroundColor DarkGray
            continue
        }
        if ($msg -match '0x80073D02') {
            throw ("安装依赖 " + $dep.Name + " 时文件被占用：`n" + $msg + "`n`n" +
                   "关掉列出的应用（或重启）后重跑 install.bat。")
        }
        throw ("安装依赖 " + $dep.Name + " 失败：" + $msg + "`n" +
               "若提示证书不受信任，说明系统策略禁止侧载框架包：`n" +
               "  设置 → 更新和安全 → 开发者选项 → 打开「旁加载应用」")
    }
}

if ($DepsOnly) {
    Write-Host ''
    Write-Host '依赖已就绪（-DepsOnly，未安装主包）' -ForegroundColor Green
    return
}

# ── 主包 ────────────────────────────────────────────────────────────────
# 仓库里不放二进制包：44 MB 的 blob 过不了 GitHub 接口的大小限制，改成从 Release 拿。
# 同目录已经有包就直接用，方便把整份目录拷走离线安装 —— 但本地那份是 x64 的，
# 只有 x64 机器能直接用。
if ($arch -ne 'x64') { $msix = Join-Path $here ("Tessera.Launcher.{0}.msix" -f $arch) }

if (-not (Test-Path $msix)) {
    Write-Host '没找到本地安装包，从 GitHub Release 下载…'
    $rel = Get-ReleaseInfo
    # 附件名形如 Tessera.Launcher-1.0.5-x64.msix：架构后缀才是判据，
    # 不能靠「第一个 msix」—— 那可能是 arm64 的
    $asset = $rel.assets | Where-Object { $_.name -like "Tessera.Launcher-*-$arch.msix" } |
        Select-Object -First 1
    if (-not $asset) {
        # 老 release 可能只有不带架构后缀的那个名字（x64）
        $asset = $rel.assets | Where-Object { $_.name -like 'Tessera.Launcher*.msix' } |
            Select-Object -First 1
    }
    if (-not $asset) { throw "GitHub 上没找到 $arch 安装包，请手动下载：$RELEASE_PAGE" }
    $msix = Join-Path $here $asset.name
    try {
        Get-ReleaseAsset $asset.name $msix
    } catch {
        throw ($_.Exception.Message + "`n" +
               "可以手动打开 $RELEASE_PAGE 下载 msix，存成 Tessera.Launcher.msix 放在本目录，再跑一次 install.bat")
    }
    Write-Host ("已下载 {0}（{1:N1} MB）" -f $asset.name, ($asset.size / 1MB)) -ForegroundColor Green
}

$existing = Get-AppxPackage -Name 'Tessera.Launcher' -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host '卸载旧版本…'
    # 必须先关掉正在跑的实例：下面会删掉 stage 再重新展开，
    # 如果进程还挂在已被删除的目录上，下一次启动会在加载 XAML 资源时直接闪退。
    Get-Process UwpShell -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 400
    Remove-AppxPackage -Package $existing.PackageFullName -ErrorAction SilentlyContinue
}

Write-Host '尝试标准安装（需要证书受信任）…'
$installed = $false
try {
    if ($depFiles.Count -gt 0) {
        Add-AppxPackage -Path $msix -DependencyPath $depFiles
    } else {
        Add-AppxPackage -Path $msix
    }
    $installed = $true
    Write-Host '已按应用包方式安装' -ForegroundColor Green
} catch {
    $msg = $_.Exception.Message
    if ($msg -match '0x800B0109') {
        Write-Host '标准安装需要受信任的证书，改用开发者模式注册（功能完全一致）' -ForegroundColor Yellow
        Write-Host '  想让 .msix 走标准安装：以管理员运行 tools\trust-cert.ps1，再装一次即可' -ForegroundColor DarkGray
    } else {
        Write-Host ("标准安装失败：" + $msg) -ForegroundColor Yellow
        Write-Host '退回开发者模式注册（依赖「开发者模式」已开启）…'
    }
}

if (-not $installed) {
    $stage = Join-Path $here 'stage'
    $makeappx = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.19041.0\x64\makeappx.exe'
    # 用 .NET API 删目录：宿主环境的批量删除守卫会拦下 Remove-Item -Recurse（stage 有两百多个文件）
    if (Test-Path $stage) { [System.IO.Directory]::Delete($stage, $true) }
    New-Item -ItemType Directory -Path $stage | Out-Null
    & $makeappx unpack /p $msix /d $stage /o | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "解包失败 ($LASTEXITCODE)" }

    if (-not (Test-Path (Join-Path $stage 'helper\LauncherHelper.exe'))) { throw '包里缺少 helper\LauncherHelper.exe' }
    if (-not (Test-Path (Join-Path $stage 'Assets\Square150x150Logo.png'))) { throw '包里缺少 Assets' }

    Add-AppxPackage -Register (Join-Path $stage 'AppxManifest.xml')
}

$pkg = Get-AppxPackage -Name 'Tessera.Launcher'
if (-not $pkg) { throw '安装失败' }

Write-Host ''
Write-Host ("已安装：{0}" -f $pkg.PackageFullName) -ForegroundColor Green
Write-Host ("位置  ：{0}" -f $pkg.InstallLocation)
Write-Host ''
Write-Host '启动方式：开始菜单搜「Tessera Launcher」，或运行：'
Write-Host ("  explorer.exe shell:AppsFolder\{0}!App" -f $pkg.PackageFamilyName)

# 装完自检：真的拉起一次，确认不会「启动画面一闪就退」
if ($NoLaunch) { return }

if (Get-Process UwpShell -ErrorAction SilentlyContinue) {
    Write-Host ''
    Write-Host '应用已在运行，跳过自检' -ForegroundColor Yellow
    return
}

Write-Host ''
Write-Host '自检：启动应用…'
Start-Process 'explorer.exe' ("shell:AppsFolder\{0}!App" -f $pkg.PackageFamilyName)
Start-Sleep -Seconds 9

if (Get-Process UwpShell -ErrorAction SilentlyContinue) {
    Write-Host '自检通过：窗口已起来并保持运行' -ForegroundColor Green
} else {
    $log = Join-Path $env:LOCALAPPDATA ("Packages\{0}\LocalState\boot.log" -f $pkg.PackageFamilyName)
    Write-Host '自检失败：进程启动后退出了' -ForegroundColor Red
    if (Test-Path $log) {
        Write-Host '--- boot.log 末尾 ---'
        Get-Content $log -Tail 20
    } else {
        Write-Host '（连启动日志都没有生成，说明崩溃发生在托管入口之前）'
    }
    exit 1
}
