#Requires -Version 5.1
<#
.SYNOPSIS
    为 Windows Terminal 生成右键「在终端中打开」子菜单的 .reg 文件，或直接安装/卸载注册表项
.DESCRIPTION
    自动检测 WT 安装路径、系统终端、WSL 发行版（读取 settings.json），
    生成安装用和卸载用的 .reg 文件，也可直接通过 -Install / -Uninstall 参数操作注册表。

    支持参数：
      -OutputDir    输出目录（默认脚本所在目录）
      -Install      直接写入注册表（需管理员权限）
      -Uninstall    直接移除注册表项（需管理员权限）
      -WhatIf       干运行模式，仅预览将要执行的变更
      -MenuVerb     自定义右键菜单显示名称（默认"在终端中打开"）
      -Silent       静默模式，不等待用户按键，适合自动化
.NOTES
    兼容 Windows PowerShell 5.1 和 PowerShell 7
    适用于 Windows 10 LTSC 及其他精简版系统
    生成 .reg 文件模式不需要管理员权限；-Install / -Uninstall 需要管理员权限
#>

param(
    [string]$OutputDir = $(if ($PSScriptRoot) { $PSScriptRoot } else { $PWD.Path }),
    [switch]$Install,
    [switch]$Uninstall,
    [switch]$WhatIf,
    [string]$MenuVerb = '在终端中打开',
    [switch]$Silent,
    [switch]$ShowMenu
)

# 控制台编码保持系统默认（中文 Windows 为 GBK/936），Write-Host 自动处理 Unicode 转换
# 如需 UTF-8 可在此取消注释：
# [Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# ============================================================
#  交互式菜单（由 bat 脚本调用）
# ============================================================
if ($ShowMenu) {
    $PS1 = $MyInvocation.MyCommand.Path
    while ($true) {
        Clear-Host
        Write-Host '  ============================================================' -ForegroundColor DarkGray
        Write-Host '    TerminalMenu - Windows Terminal 右键菜单工具' -ForegroundColor Cyan
        Write-Host '  ============================================================' -ForegroundColor DarkGray
        Write-Host ''
        Write-Host '    [1] 生成 .reg 注册表文件' -ForegroundColor White
        Write-Host '    [2] 安装右键菜单                         (需管理员)' -ForegroundColor White
        Write-Host '    [3] 卸载右键菜单                         (需管理员)' -ForegroundColor White
        Write-Host '    [4] 预览安装内容 (WhatIf)' -ForegroundColor White
        Write-Host '    [5] 自定义菜单名安装                     (需管理员)' -ForegroundColor White
        Write-Host '    [6] 退出' -ForegroundColor White
        Write-Host '  ============================================================' -ForegroundColor DarkGray
        Write-Host ''
        Write-Host '   请选择 [1-6]: ' -NoNewline -ForegroundColor Cyan

        $key = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
        $choice = $key.Character
        Write-Host "   已选择: $choice" -ForegroundColor Green
        Write-Host ''

        switch ($choice) {
            '1' {
                & $PS1
                Write-Host ''
                Write-Host '  ✓ 生成完成，请查看当前目录下的 .reg 文件' -ForegroundColor Green
                Read-Host '按回车键返回菜单'
            }
            '2' {
                $isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                if (-not $isElevated) {
                    Write-Host '  正在请求管理员权限...' -ForegroundColor Yellow
                    Start-Process PowerShell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"& '$PS1' -Install`"" -Verb RunAs -Wait
                    Write-Host '  ✓ 安装操作已在提权窗口中执行，请检查结果' -ForegroundColor Green
                } else {
                    & $PS1 -Install
                }
                Write-Host ''
                Read-Host '按回车键返回菜单'
            }
            '3' {
                $isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                if (-not $isElevated) {
                    Write-Host '  正在请求管理员权限...' -ForegroundColor Yellow
                    Start-Process PowerShell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"& '$PS1' -Uninstall`"" -Verb RunAs -Wait
                    Write-Host '  ✓ 卸载操作已在提权窗口中执行，请检查结果' -ForegroundColor Green
                } else {
                    & $PS1 -Uninstall
                }
                Write-Host ''
                Read-Host '按回车键返回菜单'
            }
            '4' {
                & $PS1 -Install -WhatIf
                Write-Host ''
                Read-Host '按回车键返回菜单'
            }
            '5' {
                $name = Read-Host '   请输入菜单名称'
                if (-not $name) { Write-Host '  已取消.' -ForegroundColor Yellow; Start-Sleep -Seconds 1; continue }
                $isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                if (-not $isElevated) {
                    Write-Host '  正在请求管理员权限...' -ForegroundColor Yellow
                    Start-Process PowerShell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"& '$PS1' -Install -MenuVerb '$name'`"" -Verb RunAs -Wait
                    Write-Host '  ✓ 安装操作已在提权窗口中执行，请检查结果' -ForegroundColor Green
                } else {
                    & $PS1 -Install -MenuVerb $name
                }
                Write-Host ''
                Read-Host '按回车键返回菜单'
            }
            '6' { Write-Host '  再见。'; exit 0 }
            default { Write-Host '  无效选择。' -ForegroundColor Red; Start-Sleep -Seconds 1 }
        }
    }
    return
}

# ============================================================
# 辅助函数
# ============================================================

function ConvertTo-RegEscaped {
    param([string]$Text)
    return $Text.Replace('\', '\\').Replace('"', '\"')
}

function Write-Header {
    param([string]$Text, [string]$Color = 'Cyan')
    if ($Silent) { return }
    $bar = [string]::new([char]0x2550, 56)
    Write-Host ""
    Write-Host $bar -ForegroundColor $Color
    Write-Host "  $Text" -ForegroundColor $Color
    Write-Host $bar -ForegroundColor $Color
}

function Write-Status {
    param([string]$Message, [string]$Color = 'White')
    # Silent 模式下仍显示错误（Red/DarkRed）和严重警告（DarkYellow）
    if ($Silent -and $Color -notin @('Red', 'DarkRed', 'DarkYellow')) { return }
    Write-Host $Message -ForegroundColor $Color
}

function Find-FirstPath {
    param([string[]]$Candidates)
    foreach ($c in $Candidates) {
        $expanded = [Environment]::ExpandEnvironmentVariables($c)
        if (Test-Path $expanded) { return $expanded }
    }
    return $null
}

function ConvertTo-SafeRegName {
    <# 将 Profile 名称转为合法的注册表键名 #>
    param([string]$Name, [string]$Fallback)
    $safe = $Name -replace '[\\/*?"<>|:\s]+', '_'
    $safe = $safe.Trim('_')
    if ([string]::IsNullOrWhiteSpace($safe)) { $safe = $Fallback }
    return $safe
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-AdminElevation {
    param([string[]]$ExtraArgs)
    $argList = @("-ExecutionPolicy", "Bypass", "-File", $PSCommandPath)
    $argList += $ExtraArgs
    if ($MenuVerb -ne '在终端中打开') { $argList += "-MenuVerb", $MenuVerb }
    if ($Silent) { $argList += "-Silent" }
    Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs
}

function Remove-JsonCComments {
    <# 移除 JSONC 注释（行注释 // 和块注释 /* */）及尾逗号 #>
    param([string]$JsonText)
    # 移除块注释 /* ... */
    $JsonText = $JsonText -replace '/\*[\s\S]*?\*/', ''
    # 移除行注释 //（但不移除 URL 中的 //）
    $JsonText = $JsonText -replace '(?m)^\s*//.*$', ''
    # 移除尾逗号
    $JsonText = $JsonText -replace ',\s*([\]}])', '$1'
    return $JsonText
}

# ============================================================
# 卸载模式：直接移除注册表项
# ============================================================

$regBasePaths = @(
    'HKCU:\Software\Classes\Directory\Background\shell\OpenWTHere',
    'HKCU:\Software\Classes\Directory\shell\OpenWTHere'
)

if ($Uninstall) {
    Write-Header "卸载右键菜单"

    if (-not (Test-IsAdmin)) {
        Write-Status "  ⚠ 卸载需要管理员权限，正在提权..." 'Yellow'
        Request-AdminElevation "-Uninstall"
        exit 0
    }

    $removed = 0
    foreach ($regBase in $regBasePaths) {
        if (Test-Path $regBase) {
            if ($WhatIf) {
                Write-Status "  [WhatIf] 将移除: $regBase" 'Yellow'
            } else {
                try {
                    Remove-Item -Path $regBase -Recurse -Force -ErrorAction Stop
                    Write-Status "  ✓ 已移除: $regBase" 'Green'
                    $removed++
                } catch {
                    Write-Status "  ✗ 移除失败: $regBase - $($_.Exception.Message)" 'Red'
                }
            }
        } else {
            Write-Status "  ⊘ 不存在: $regBase" 'DarkGray'
        }
    }

    if ($WhatIf) {
        Write-Status ""
        Write-Status "  [WhatIf] 以上为预览，未实际执行任何操作" 'Yellow'
    } elseif ($removed -gt 0) {
        Write-Status ""
        Write-Status "  ✓ 卸载完成，已移除 $removed 个注册表项" 'Green'
    } else {
        Write-Status ""
        Write-Status "  ⊘ 未找到需要移除的注册表项" 'DarkGray'
    }

    if (-not $Silent) { Write-Host "按任意键退出..."; $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') | Out-Null }
    exit 0
}

# ============================================================
# 步骤 1 / 6  部署图标 + 检测 Windows Terminal
# ============================================================

Write-Header "步骤 1/6 ：检测 Windows Terminal"

# ----- 部署图标文件 -----
# WindowsApps 目录权限受限，无法直接读取包内图标，
# 因此将本地 terminal.ico 复制到 App Execution Alias 目录作为固定图标源
$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { $PWD.Path }
$localIcoSrc = Join-Path $scriptDir 'terminal.ico'
$localIcoDst = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\terminal.ico'

$wtIconPath = $localIcoDst   # 供子菜单项 fallback 使用
$wtIco      = $localIcoDst   # 主菜单图标

if (Test-Path $localIcoSrc) {
    try {
        Copy-Item -Path $localIcoSrc -Destination $localIcoDst -Force -ErrorAction Stop
        Write-Status "  ✓ 图标已部署: $localIcoDst" 'Green'
    } catch {
        # 复制失败（如目录不存在或无权限），直接用源文件路径
        $wtIconPath = $localIcoSrc
        $wtIco      = $localIcoSrc
        Write-Status "  ℹ 图标使用源文件: $localIcoSrc" 'DarkGray'
    }
} else {
    Write-Status "  ⚠ 未找到图标文件: $localIcoSrc，将使用 wt.exe 作为图标" 'Yellow'
    $wtIco = 'wt.exe'
}

# ----- 检测 Windows Terminal -----
$wtDir  = $null
$wtVer  = $null
$isPreview = $false

# WT 现在仅通过 Windows 商店安装，使用 App Execution Alias 注册到 PATH
$wtInPath = Get-Command wt.exe -ErrorAction SilentlyContinue

if ($wtInPath) {
    $wtDir = Split-Path $wtInPath.Source -Parent

    # 用 Get-AppxPackage 获取版本号（不依赖 WindowsApps 目录访问权限）
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction Stop
        if ($pkg) { $wtVer = $pkg.Version }
    } catch { }

    if (-not $wtVer) {
        try {
            $pkg = Get-AppxPackage -Name 'Microsoft.WindowsTerminalPreview' -ErrorAction Stop
            if ($pkg) {
                $wtVer = $pkg.Version
                $isPreview = $true
            }
        } catch { }
    }

    if (-not $wtVer) { $wtVer = '?' }
}

if (-not $wtDir) {
    Write-Status "  ✗ 未检测到 Windows Terminal" 'Red'
    Write-Status "  请先安装：winget install Microsoft.WindowsTerminal" 'Yellow'
    if ($PSVersionTable.PSVersion.Major -ge 7) {
        Write-Status ""
        Write-Status "  💡 如果已安装但检测不到，请检查 App Execution Alias 设置：" 'Yellow'
        Write-Status "     系统设置 → 应用 → 应用执行别名 → 启用 wt.exe" 'Yellow'
    }
    if (-not $Silent) { Write-Host "按任意键退出..."; $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') | Out-Null }
    exit 1
}

$previewTag = ''
if ($isPreview) { $previewTag = ' (Preview)' }

Write-Status "  ✓ 版本     : ${wtVer}${previewTag}" 'Green'
Write-Status "  ✓ 安装路径 : $wtDir" 'Green'
Write-Status "  ✓ 图标文件 : $wtIco" 'Gray'

if (-not $wtInPath) {
    Write-Status "  ⚠ wt.exe 不在 PATH 中，右键菜单命令可能无法执行" 'Yellow'
    Write-Status "    请在「系统设置 → 应用 → 应用执行别名」中启用 wt.exe" 'Yellow'
}

# ============================================================
# 步骤 2 / 6  读取 Windows Terminal 配置文件
# ============================================================

Write-Header "步骤 2/6 ：读取 settings.json"

# 自动检测 settings.json 路径（兼容稳定版和 Preview 版）
$wtFamilyName = if ($isPreview) {
    'Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe'
} else {
    'Microsoft.WindowsTerminal_8wekyb3d8bbwe'
}
$settingsPath = Join-Path $env:LOCALAPPDATA "Packages\$wtFamilyName\LocalState\settings.json"

# 如果主路径不存在，尝试搜索所有可能的 WT 包
if (-not (Test-Path $settingsPath)) {
    $pkgRoot = Join-Path $env:LOCALAPPDATA 'Packages'
    $altSettings = @(Get-ChildItem -Path $pkgRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'Microsoft.WindowsTerminal*' } |
        ForEach-Object {
            $candidate = Join-Path $_.FullName 'LocalState\settings.json'
            if (Test-Path $candidate) { $candidate }
        })

    if ($altSettings.Count -gt 0) {
        $settingsPath = $altSettings[0]
        Write-Status "  ℹ 使用备选配置路径: $settingsPath" 'Yellow'
    }
}

$wtProfiles = @()

if (Test-Path $settingsPath) {
    Write-Status "  ✓ 配置文件 : $settingsPath" 'Green'

    try {
        $jsonText = [IO.File]::ReadAllText($settingsPath, [Text.Encoding]::UTF8)
        # 清理 JSONC 注释和尾逗号（增强版，支持块注释）
        $jsonText = Remove-JsonCComments $jsonText

        $settings   = $jsonText | ConvertFrom-Json
        $wtProfiles = @(($settings.profiles.list) | Where-Object { -not $_.hidden })

        # 过滤已卸载应用商店应用（Appx）的残留动态 Profile
        # Appx 动态 Profile 的 source 即包 FamilyName（Publisher.Name_Hash），
        # 应用卸载后 settings.json 中的条目会残留但已失效，wt.exe -p 无法打开
        $validProfiles = [System.Collections.ArrayList]::new()
        foreach ($p in $wtProfiles) {
            $src = [string]$p.source
            if ($src -match '^[A-Za-z0-9.]+\.[A-Za-z0-9.]+_[a-z0-9]+$' -and
                -not (Test-Path (Join-Path $env:LOCALAPPDATA "Packages\$src"))) {
                Write-Status "  ⊘ 跳过失效 Profile（来源应用已卸载）: $([string]$p.name)" 'DarkYellow'
                continue
            }
            [void]$validProfiles.Add($p)
        }
        $wtProfiles = @($validProfiles)

        Write-Status "  ✓ 找到 $($wtProfiles.Count) 个可见 Profile" 'Green'
    }
    catch {
        Write-Status "  ⚠ 解析失败: $($_.Exception.Message)" 'Yellow'
    }
}
else {
    Write-Status "  ⚠ 未找到配置文件，将使用默认 Profile 名称" 'Yellow'
    Write-Status "    预期路径: $settingsPath" 'Gray'
}

# ============================================================
# 步骤 3 / 6  检测终端 & 匹配 Profile 名称
# ============================================================

Write-Header "步骤 3/6 ：检测终端与 Profile"

$menuItems = [System.Collections.ArrayList]::new()

function Get-ExeFromCommandLine {
    param([string]$CmdLine)
    # 提取引号内的 exe 路径
    if ($CmdLine -match '"([^"]+\.exe)"') { return $Matches[1] }
    # 提取开头的绝对路径
    if ($CmdLine -match '^([A-Za-z]:\\[^ ]+\.exe)') { return $Matches[1] }
    # 提取带环境变量的路径
    if ($CmdLine -match '^(%[^%]+%[^ ]+\.exe)') { return [Environment]::ExpandEnvironmentVariables($Matches[1]) }
    return $null
}

function Get-ProfileIcon {
    param($ProfileObj, [string]$Fallback)
    if ($ProfileObj -and $ProfileObj.icon) {
        $ico = [string]$ProfileObj.icon
        if ($ico -match '^ms-appx://') { return $Fallback }
        if ($ico -match '^[A-Za-z]:\\' -and (Test-Path $ico)) { return $ico }
    }
    return $Fallback
}

# ---------- 默认配置（总是第一个，编号 000）----------
[void]$menuItems.Add(@{
    DisplayName = '默认配置'; ProfileName = ''; Type = 'Default'
    IconPath    = $wtIconPath; RegistryKey = '000Default'
})
Write-Status "  ✓ 默认配置" 'Green'

$profileNum = 1   # 从 001 开始
$foundWSL   = $false

# 按 settings.json 中的顺序遍历 profile
foreach ($p in $wtProfiles) {
    $pName   = [string]$p.name
    $cmdLine = [string]$p.commandline
    $source  = [string]$p.source

    # ---------- WSL ----------
    if ($source -eq 'Microsoft.WSL' -or $source -eq 'Windows.Terminal.Wsl') {
        $ico = Get-ProfileIcon $p 'wsl.exe'
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = 'WSL: ' + $pName; ProfileName = $pName
            IconPath = $ico; Type = 'WSL'; RegistryKey = "${num}WSL_$pName"
        })
        $foundWSL = $true; $profileNum++
        Write-Status "  ✓ WSL: $pName             →  `"$pName`"" 'Green'
        continue
    }

    # ---------- PowerShell 7 ----------
    if ($cmdLine -match 'pwsh' -or $source -eq 'Windows.Terminal.PowershellCore' -or $pName -match 'PowerShell\s*7|pwsh') {
        $pwshExe = Get-Command pwsh.exe -ErrorAction SilentlyContinue
        if (-not $pwshExe) { $pwshExe = Get-ExeFromCommandLine $cmdLine }
        $pwshFallback = $(if ($pwshExe) {
            $pwshDir = if ($pwshExe -is [string]) { Split-Path $pwshExe -Parent } else { Split-Path $pwshExe.Source -Parent }
            $icoAsset = Join-Path $pwshDir 'assets\Powershell_black.ico'
            if (Test-Path $icoAsset) { $icoAsset } else { if ($pwshExe -is [string]) { $pwshExe } else { $pwshExe.Source } }
        } else { 'pwsh.exe' })
        $ico = Get-ProfileIcon $p $pwshFallback
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = 'PowerShell 7'; ProfileName = $pName
            IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}PowerShell"
        })
        $profileNum++
        Write-Status "  ✓ PowerShell 7            →  `"$pName`"" 'Green'
        continue
    }

    # ---------- Windows PowerShell ----------
    if ($cmdLine -match 'powershell' -or $source -eq 'Windows.Terminal.PowerShell' -or $pName -match 'Windows\s*PowerShell') {
        $psExe = Get-Command powershell.exe -ErrorAction SilentlyContinue
        if (-not $psExe) { $psExe = Get-ExeFromCommandLine $cmdLine }
        $psFallback = if ($psExe) { if ($psExe -is [string]) { $psExe } else { $psExe.Source } } else { 'powershell.exe' }
        $ico = Get-ProfileIcon $p $psFallback
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = 'Windows PowerShell'; ProfileName = $pName
            IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}Windows_PowerShell"
        })
        $profileNum++
        Write-Status "  ✓ Windows PowerShell      →  `"$pName`"" 'Green'
        continue
    }

    # ---------- CMD ----------
    if ($cmdLine -match 'cmd\.exe' -or $pName -match '命令提示符|Command\s*Prompt') {
        $cmdExe = Get-Command cmd.exe -ErrorAction SilentlyContinue
        if (-not $cmdExe) { $cmdExe = Get-ExeFromCommandLine $cmdLine }
        $cmdFallback = if ($cmdExe) { if ($cmdExe -is [string]) { $cmdExe } else { $cmdExe.Source } } else { 'cmd.exe' }
        $ico = Get-ProfileIcon $p $cmdFallback
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = '命令提示符'; ProfileName = $pName
            IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}CMD"
        })
        $profileNum++
        Write-Status "  ✓ 命令提示符              →  `"$pName`"" 'Green'
        continue
    }

    # ---------- Git Bash ----------
    if ($cmdLine -match 'git\.bash|git-bash|\\Git\\' -or $source -eq 'Git') {
        $gitIcon = Find-FirstPath @(
            '%ProgramFiles%\Git\mingw64\share\git\git-for-windows.ico'
        )
        if (-not $gitIcon) {
            $gitIcon = Find-FirstPath @(
                '%ProgramFiles%\Git\git-bash.exe',
                '%ProgramFiles(x86)%\Git\git-bash.exe',
                '%LOCALAPPDATA%\Programs\Git\git-bash.exe'
            )
        }
        $gitFallback = if ($gitIcon) { $gitIcon } else { $wtIconPath }
        $ico = Get-ProfileIcon $p $gitFallback
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = 'Git Bash'; ProfileName = $pName
            IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}Git_Bash"
        })
        $profileNum++
        Write-Status "  ✓ Git Bash                →  `"$pName`"" 'Green'
        continue
    }

    # ---------- MSYS2 ----------
    if ($cmdLine -match 'msys2|msys64|mingw64' -or $pName -match 'MSYS2|MSYS64') {
        $msysIcon = Find-FirstPath @(
            '%SystemDrive%\msys64\ucrt64.ico',
            '%SystemDrive%\msys64\clang64.ico',
            '%SystemDrive%\msys64\msys2.ico'
        )
        if (-not $msysIcon) {
            $msysDir = [Environment]::ExpandEnvironmentVariables('%SystemDrive%\msys64')
            if (Test-Path $msysDir) {
                $msysIcon = @(Get-ChildItem $msysDir -Filter '*.ico' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
            }
        }
        $msysFallback = if ($msysIcon) { $msysIcon } else { $wtIconPath }
        $ico = Get-ProfileIcon $p $msysFallback
        $num = '{0:D3}' -f $profileNum
        [void]$menuItems.Add(@{
            DisplayName = 'MSYS2'; ProfileName = $pName
            IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}MSYS2"
        })
        $profileNum++
        Write-Status "  ✓ MSYS2                   →  `"$pName`"" 'Green'
        continue
    }

    # ---------- 其他未识别 Profile ----------
    $ico = Get-ProfileIcon $p $null
    if (-not $ico) {
        $exeFromCmd = Get-ExeFromCommandLine $cmdLine
        $ico = if ($exeFromCmd -and (Test-Path $exeFromCmd)) { $exeFromCmd } else { $wtIconPath }
    }
    $num = '{0:D3}' -f $profileNum
    $safeKey = ConvertTo-SafeRegName -Name $pName -Fallback "Profile_$profileNum"
    [void]$menuItems.Add(@{
        DisplayName = $pName; ProfileName = $pName
        IconPath = $ico; Type = 'Shell'; RegistryKey = "${num}$safeKey"
    })
    $profileNum++
    Write-Status "  ✓ $pName                  →  `"$pName`"" 'Green'
}

# ===== WSL 回退（settings.json 中无 WSL profile 但 wsl 已安装）=====
if (-not $foundWSL) {
    $wslCmd = Get-Command wsl.exe -ErrorAction SilentlyContinue
    if ($wslCmd) {
        Write-Status "  ⚠ 配置文件中无 WSL Profile，尝试 wsl -l 检测..." 'Yellow'
        $distros = @()
        try {
            $raw = wsl.exe -l -q 2>&1
            $errorOutput = @($raw | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
            if ($errorOutput.Count -gt 0) {
                Write-Status "  ⊘ wsl -l -q 执行失败，跳过 WSL 检测" 'Gray'
            } else {
                $distros = @($raw |
                    ForEach-Object { $_ -replace '\x00', '' } |
                    Where-Object { $_.Trim() } |
                    ForEach-Object { $_.Trim() } |
                    Where-Object { $_ -match '^[A-Za-z][A-Za-z0-9._-]+$' })
                foreach ($d in $distros) {
                    $num = '{0:D3}' -f $profileNum
                    [void]$menuItems.Add(@{
                        DisplayName = 'WSL: ' + $d; ProfileName = $d
                        IconPath = 'wsl.exe'; Type = 'WSL'; RegistryKey = "${num}WSL_$d"
                    })
                    $profileNum++
                    Write-Status ("  ✓ WSL (fallback): " + $d + '  →  "' + $d + '"') 'Green'
                }
                if ($distros.Count -eq 0) {
                    Write-Status "  ⊘ 未检测到 WSL 发行版" 'DarkGray'
                }
            }
        }
        catch {
            Write-Status "  ⚠ 无法检测 WSL 发行版" 'Yellow'
        }
    }
    else {
        Write-Status "  ⊘ 未检测到 WSL" 'DarkGray'
    }
}

# ============================================================
# 步骤 4 / 6  检测摘要
# ============================================================

Write-Header "步骤 4/6 ：检测摘要"

if ($menuItems.Count -eq 0) {
    Write-Status "  ✗ 未检测到任何可用终端，无法生成注册表" 'Red'
    if (-not $Silent) { Write-Host "按任意键退出..."; $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') | Out-Null }
    exit 1
}

Write-Status ""
Write-Status "  序号  类型       显示名称                  WT Profile 名称" 'White'
Write-Status "  ────  ────────  ─────────────────────────  ──────────────────────" 'DarkGray'

for ($i = 0; $i -lt $menuItems.Count; $i++) {
    $m = $menuItems[$i]
    $n = ($i + 1).ToString().PadLeft(4)
    $t = $m.Type.PadRight(9)
    $d = $m.DisplayName.PadRight(25)
    Write-Status ("  $n   $t  $d  `"" + $m.ProfileName + '"') 'White'
}

Write-Status ""
Write-Status "  图标路径:" 'DarkGray'
Write-Status ("    WT 图标 : " + $wtIco) 'DarkGray'
foreach ($m in $menuItems) {
    Write-Status ("    " + $m.DisplayName.PadRight(22) + ": " + $m.IconPath) 'DarkGray'
}

# ============================================================
# 步骤 5 / 6  生成注册表项
# ============================================================

Write-Header "步骤 5/6 ：生成注册表项"

$regBasePathsReg = @(
    'HKEY_CURRENT_USER\Software\Classes\Directory\Background\shell\OpenWTHere',
    'HKEY_CURRENT_USER\Software\Classes\Directory\shell\OpenWTHere'
)

# ------ 构建注册表内容 ------
$lines = [System.Collections.ArrayList]::new()
[void]$lines.Add('Windows Registry Editor Version 5.00')
[void]$lines.Add('')

$escWtIcon = ConvertTo-RegEscaped $wtIco
$escMenuVerb = ConvertTo-RegEscaped $MenuVerb

foreach ($regBase in $regBasePathsReg) {

    # 每组独立的重名处理
    $nameSeen = @{}

    # === 主菜单 ===
    [void]$lines.Add("[$regBase]")
    [void]$lines.Add('@=""')
    [void]$lines.Add("`"MUIVerb`"=`"$escMenuVerb`"")
    [void]$lines.Add("`"Icon`"=`"$escWtIcon`"")
    [void]$lines.Add("`"SubCommands`"=`"`"")
    [void]$lines.Add('')

    # === 子菜单 ===
    foreach ($m in $menuItems) {
        if ($m.RegistryKey) {
            $safeName = $m.RegistryKey
        } else {
            $safeName = ConvertTo-SafeRegName -Name $m.ProfileName -Fallback "Profile_$($menuItems.IndexOf($m))"
        }

        # 重名处理
        if ($nameSeen.ContainsKey($safeName)) {
            $nameSeen[$safeName]++
            $safeName = $safeName + '_' + $nameSeen[$safeName]
        }
        else {
            $nameSeen[$safeName] = 1
        }

        $verbPath = "$regBase\shell\$safeName"
        $escIcon  = ConvertTo-RegEscaped $m.IconPath

        [void]$lines.Add("[$verbPath]")
        [void]$lines.Add("@=`"$($m.DisplayName)`"")
        [void]$lines.Add("`"Icon`"=`"$escIcon`"")
        [void]$lines.Add('')

        # Background（空白处）用 %V，Directory（图标）用 %1
        $dirVar = if ($regBase -match 'Background') { '%V' } else { '%1' }
        if ([string]::IsNullOrEmpty($m.ProfileName)) {
            $rawCmd = "wt.exe -d `"$dirVar`""
        } else {
            $rawCmd = 'wt.exe -p "' + $m.ProfileName + '" -d "' + $dirVar + '"'
        }
        $escCmd = ConvertTo-RegEscaped $rawCmd

        [void]$lines.Add("[$verbPath\command]")
        [void]$lines.Add("@=`"$escCmd`"")
        [void]$lines.Add('')
    }
}

# ------ 模式分支：直接安装 vs 生成 .reg 文件 ------

if ($Install) {
    # ===== 直接安装模式 =====
    if (-not (Test-IsAdmin)) {
        Write-Status "  ⚠ 安装需要管理员权限，正在提权..." 'Yellow'
        Request-AdminElevation "-Install"
        exit 0
    }

    $writtenKeys = [System.Collections.ArrayList]::new()
    $hasError = $false

    foreach ($regBase in $regBasePaths) {
        if ($WhatIf) {
            Write-Status "  [WhatIf] 将创建: $regBase" 'Yellow'
        } else {
            try {
                if (-not (Test-Path $regBase)) {
                    New-Item -Path $regBase -Force -ErrorAction Stop | Out-Null
                }
                Set-ItemProperty -Path $regBase -Name 'MUIVerb' -Value $MenuVerb -ErrorAction Stop
                Set-ItemProperty -Path $regBase -Name 'Icon' -Value $wtIco -ErrorAction Stop
                Set-ItemProperty -Path $regBase -Name 'SubCommands' -Value '' -ErrorAction Stop
                [void]$writtenKeys.Add($regBase)
                Write-Status "  ✓ 主菜单: $regBase" 'Green'
            } catch {
                Write-Status "  ✗ 创建主菜单失败: $regBase - $($_.Exception.Message)" 'Red'
                $hasError = $true
            }
        }

        # 子菜单
        $nameSeen = @{}
        foreach ($m in $menuItems) {
            if ($m.RegistryKey) {
                $safeName = $m.RegistryKey
            } else {
                $safeName = ConvertTo-SafeRegName -Name $m.ProfileName -Fallback "Profile_$($menuItems.IndexOf($m))"
            }
            if ($nameSeen.ContainsKey($safeName)) {
                $nameSeen[$safeName]++
                $safeName = $safeName + '_' + $nameSeen[$safeName]
            } else {
                $nameSeen[$safeName] = 1
            }

            $verbPath = Join-Path $regBase "shell\$safeName"
            $dirVar = if ($regBase -match 'Background') { '%V' } else { '%1' }
            if ([string]::IsNullOrEmpty($m.ProfileName)) {
                $cmdValue = "wt.exe -d `"$dirVar`""
            } else {
                $cmdValue = 'wt.exe -p "' + $m.ProfileName + '" -d "' + $dirVar + '"'
            }

            if ($WhatIf) {
                Write-Status "  [WhatIf] 将创建: shell\$safeName → $($m.DisplayName)" 'Yellow'
            } else {
                try {
                    if (-not (Test-Path $verbPath)) {
                        New-Item -Path $verbPath -Force -ErrorAction Stop | Out-Null
                    }
                    Set-ItemProperty -Path $verbPath -Name '(Default)' -Value $m.DisplayName -ErrorAction Stop
                    Set-ItemProperty -Path $verbPath -Name 'Icon' -Value $m.IconPath -ErrorAction Stop

                    $cmdPath = Join-Path $verbPath 'command'
                    if (-not (Test-Path $cmdPath)) {
                        New-Item -Path $cmdPath -Force -ErrorAction Stop | Out-Null
                    }
                    Set-ItemProperty -Path $cmdPath -Name '(Default)' -Value $cmdValue -ErrorAction Stop

                    [void]$writtenKeys.Add($verbPath)
                    Write-Status "  ✓ 子菜单: shell\$safeName → $($m.DisplayName)" 'Green'
                } catch {
                    Write-Status "  ✗ 创建子菜单失败: shell\$safeName - $($_.Exception.Message)" 'Red'
                    $hasError = $true
                    # 回滚已写入的项
                    Write-Status "  ↩ 正在回滚已写入的注册表项..." 'Yellow'
                    foreach ($key in $writtenKeys) {
                        try {
                            Remove-Item -Path $key -Recurse -Force -ErrorAction SilentlyContinue
                        } catch {
                            # 回滚过程中的错误忽略，继续尝试回滚其他项
                        }
                    }
                    Write-Status "  ✗ 回滚完成，安装已中止" 'Red'
                    if (-not $Silent) { Write-Host "按任意键退出..."; $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') | Out-Null }
                    exit 1
                }
            }
        }
    }

    if ($WhatIf) {
        Write-Status ""
        Write-Status "  [WhatIf] 以上为预览，未实际执行任何操作" 'Yellow'
    } elseif (-not $hasError) {
        Write-Status ""
        Write-Status "  ✓ 安装完成！右键桌面/文件夹空白处 → 「$MenuVerb」验证效果" 'Green'
    }

} else {
    # ===== 生成 .reg 文件模式 =====
    $installPath = Join-Path $OutputDir 'wt-context-menu-install.reg'
    $removePath  = Join-Path $OutputDir 'wt-context-menu-remove.reg'

    $regContent = ($lines -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText($installPath, $regContent, [Text.Encoding]::Unicode)
    Write-Status "  ✓ 安装文件 : $installPath" 'Green'

    # ------ 构建卸载 .reg ------
    $delLines = [System.Collections.ArrayList]::new()
    [void]$delLines.Add('Windows Registry Editor Version 5.00')
    [void]$delLines.Add('')

    foreach ($regBase in $regBasePathsReg) {
        [void]$delLines.Add("[-$regBase]")
    }

    $delContent = ($delLines -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText($removePath, $delContent, [Text.Encoding]::Unicode)
    Write-Status "  ✓ 卸载文件 : $removePath" 'Green'

    # ------ 预览注册表结构 ------
    Write-Status ""
    Write-Status "  📋 注册表结构预览:" 'White'
    Write-Status ""
    foreach ($regBase in $regBasePathsReg) {
        $shortBase = $regBase -replace '^HKEY_CURRENT_USER\\', 'HKCU\'
        Write-Status "  $shortBase" 'Yellow'

        $nameSeenPreview = @{}
        for ($i = 0; $i -lt $menuItems.Count; $i++) {
            $m = $menuItems[$i]
            if ($m.RegistryKey) {
                $safeName = $m.RegistryKey
            } else {
                $safeName = ConvertTo-SafeRegName -Name $m.ProfileName -Fallback "Profile_$i"
            }
            if ($nameSeenPreview.ContainsKey($safeName)) {
                $nameSeenPreview[$safeName]++
                $safeName = $safeName + '_' + $nameSeenPreview[$safeName]
            }
            else {
                $nameSeenPreview[$safeName] = 1
            }

            $isLast = ($i -eq $menuItems.Count - 1)
            $branch = if ($isLast) { '  └──' } else { '  ├──' }
            Write-Status ("  $branch shell\$safeName  →  `"$($m.DisplayName)`"") 'Gray'
        }
        Write-Status ""
    }

    Write-Status "  📌 后续操作:" 'Cyan'
    Write-Status ""
    Write-Status "  ①  双击导入安装文件（需管理员权限）：" 'White'
    Write-Status "      $installPath" 'Yellow'
    Write-Status ""
    Write-Status "  ②  右键桌面/文件夹空白处 → 「$MenuVerb」验证效果" 'White'
    Write-Status ""
    Write-Status "  ③  如需移除菜单，双击卸载文件（需管理员权限）：" 'White'
    Write-Status "      $removePath" 'Yellow'
    Write-Status ""
    Write-Status "  💡 也可以使用 -Install 参数直接安装，或 -Uninstall 参数直接卸载" 'Cyan'
}

# ============================================================
# 步骤 6 / 6  写入日志
# ============================================================

Write-Header "步骤 6/6 ：写入日志"

$logPath = Join-Path $OutputDir 'generation_log.txt'
$logLines = [System.Collections.ArrayList]::new()

[void]$logLines.Add("生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$logLines.Add("WT 版本: ${wtVer}${previewTag}")
[void]$logLines.Add("WT 路径: $wtDir")
[void]$logLines.Add("配置文件: $settingsPath")
[void]$logLines.Add("菜单名称: $MenuVerb")
[void]$logLines.Add("执行模式: $(if ($Install) { '直接安装' } elseif ($Uninstall) { '直接卸载' } else { '生成.reg文件' })")
if ($WhatIf) { [void]$logLines.Add("WhatIf: 是") }
[void]$logLines.Add("")
[void]$logLines.Add("Profiles:")
[void]$logLines.Add("--------")

for ($i = 0; $i -lt $menuItems.Count; $i++) {
    $m = $menuItems[$i]
    [void]$logLines.Add("$($i+1). $($m.DisplayName) -> $($m.IconPath) [Profile: $($m.ProfileName)]")
}

[void]$logLines.Add("")
[void]$logLines.Add("注册表路径:")
foreach ($regBase in $regBasePathsReg) {
    [void]$logLines.Add("  $regBase")
}

$logContent = ($logLines -join "`r`n") + "`r`n"
[IO.File]::WriteAllText($logPath, $logContent, [Text.Encoding]::UTF8)
Write-Status "  ✓ 日志文件 : $logPath" 'Green'

# ============================================================
# 完成
# ============================================================

Write-Header "完成！" 'Green'

if (-not $Silent) { Write-Host "按任意键退出..."; $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') | Out-Null }
