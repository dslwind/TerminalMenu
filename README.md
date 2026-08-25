<p align="center">
  <img src="terminal.ico" width="64" height="64" alt="TerminalMenu">
</p>

<h1 align="center">TerminalMenu</h1>

<p align="center">
  Windows Terminal 右键菜单工具 — 在资源管理器右键菜单中快速启动指定终端
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-blue?logo=powershell&logoColor=white" alt="PowerShell">
  <img src="https://img.shields.io/badge/Windows-10%2F11-blue?logo=windows&logoColor=white" alt="Windows">
</p>

---

## 目录

- [快速开始](#快速开始)
- [功能特性](#功能特性)
- [使用指南](#使用指南)
  - [方式一：生成 .reg 文件（推荐新手）](#方式一生成-reg-文件推荐新手)
  - [方式二：直接安装/卸载（推荐进阶用户）](#方式二直接安装卸载推荐进阶用户)
  - [交互式菜单](#交互式菜单)
  - [卸载与更新菜单](#卸载与更新菜单)
- [参数说明](#参数说明)
- [文件说明](#文件说明)
- [工作原理](#工作原理)
- [常见问题](#常见问题)
- [效果预览](#效果预览)

---

## 快速开始

> 前提：已安装 Windows Terminal（Windows 11 自带；Windows 10 / LTSC 可运行 `winget install Microsoft.WindowsTerminal` 安装）。

```powershell
# 0. 获取项目（或在仓库页面 Download ZIP 后解压）
git clone https://github.com/dslwind/TerminalMenu.git
cd TerminalMenu

# 1. 生成 .reg 文件
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1

# 2. 双击生成的 wt-context-menu-install.reg 导入

# 3. 右键文件夹 → "在终端中打开"
```

> 💡 所有注册表项均写入 `HKEY_CURRENT_USER`，导入 .reg **无需管理员权限**。`-Install` / `-Uninstall` 当前版本会自动弹出 UAC 请求提权，确认即可。

---

## 功能特性

- ✅ **双位置支持** — 同时注册文件夹图标右键菜单和文件夹空白处右键菜单
- ✅ **自动检测 WT** — 自动定位 Windows Terminal 安装路径，兼容 LTSC 精简版系统
- ✅ **自动识别 Profile** — 读取 `settings.json`，列出所有可见 Profile 作为子菜单项
- ✅ **失效 Profile 过滤** — 自动跳过来源 Appx 应用已卸载的残留 Profile，避免生成不可用的菜单项
- ✅ **智能图标匹配** — 自动为 PowerShell、CMD、Git Bash、WSL、MSYS2 匹配对应图标
- ✅ **自定义图标** — 支持 Profile 中自定义的 `icon` 字段
- ✅ **双模式** — 生成 .reg 文件（手动导入）或直接安装/卸载（一键操作）
- ✅ **预览模式** — `-WhatIf` 参数预览变更，不实际写入注册表
- ✅ **自定义菜单名** — `-MenuVerb` 参数自定义右键菜单显示文字
- ✅ **错误回滚** — 直接安装失败时自动清理已写入的注册表项
- ✅ **静默模式** — `-Silent` 参数适合自动化脚本调用
- ✅ **跨版本兼容** — 兼容 Windows PowerShell 5.1 和 PowerShell 7
- ✅ **交互菜单** — 双击 `.bat` 文件启动图形化选择界面

---

## 使用指南

### 方式一：生成 .reg 文件（推荐新手）

无需管理员权限即可完成（所有键写入 HKCU），生成后手动导入注册表。

**步骤 1：运行脚本**

双击 `generate_terminal_menu.bat`（在交互式菜单中选择 [1] 生成 .reg 文件），或在 PowerShell 中直接运行：

```powershell
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1
```

会在当前目录生成两个文件：

- `wt-context-menu-install.reg` — 安装用注册表文件
- `wt-context-menu-remove.reg` — 卸载用注册表文件

**步骤 2：导入注册表**

双击 `wt-context-menu-install.reg`，确认导入。

**步骤 3：验证效果**

右键任意文件夹，或文件夹内部空白处 → 菜单「在终端中打开」。

**卸载方法**

双击 `wt-context-menu-remove.reg` 导入即可移除所有注册表项，详见[卸载与更新菜单](#卸载与更新菜单)。

---

### 方式二：直接安装/卸载（推荐进阶用户）

通过命令行参数一键操作，脚本会自动请求管理员权限。

```powershell
# 直接安装（自动提权）
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Install

# 直接卸载
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Uninstall

# 预览将要安装的内容（不实际写入）
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Install -WhatIf

# 自定义菜单名称
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Install -MenuVerb "Open Terminal Here"

# 静默安装（适合自动化脚本）
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Install -Silent
```

> 💡 `-Install` 和 `-Uninstall` 参数会自动检测是否以管理员身份运行，如未提权则自动弹出 UAC 窗口请求权限。由于所有键均写入 HKCU，提权并非必需，直接确认 UAC 即可。

---

### 交互式菜单

双击 `generate_terminal_menu.bat` 即可启动交互式菜单：

```
============================================================
  TerminalMenu - Windows Terminal 右键菜单工具
============================================================

  [1] 生成 .reg 注册表文件
  [2] 安装右键菜单                         (需管理员)
  [3] 卸载右键菜单                         (需管理员)
  [4] 预览安装内容 (WhatIf)
  [5] 自定义菜单名安装                     (需管理员)
  [6] 退出
============================================================

  请选择 [1-6]:
```

---

### 卸载与更新菜单

**卸载**

任选其一：

```powershell
# 方式 A：双击 wt-context-menu-remove.reg 导入

# 方式 B：命令行卸载（自动提权）
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Uninstall
```

**更新（新增 / 删除终端 Profile 后）**

> ⚠ `.reg` 导入只会合并且**不会删除**已存在的旧键。直接导入新生成的 install.reg 会导致旧菜单项残留（例如删除某个 Profile 后，其菜单项依然存在）。

正确流程：**先卸载，再安装**

```powershell
# 1. 先移除旧菜单
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Uninstall

# 2. 重新生成并安装
powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Install
```

---

## 参数说明

| 参数 | 类型 | 说明 |
|------|------|------|
| `-OutputDir` | String | 输出目录，默认脚本所在目录 |
| `-Install` | Switch | 直接写入注册表，需管理员权限（自动提权） |
| `-Uninstall` | Switch | 移除注册表项，需管理员权限（自动提权） |
| `-WhatIf` | Switch | 干运行模式，仅预览将要执行的变更，不实际写入 |
| `-MenuVerb` | String | 自定义右键菜单显示名称，默认 `"在终端中打开"` |
| `-Silent` | Switch | 静默模式，抑制非关键输出，不等待用户按键，适合自动化脚本 |
| `-ShowMenu` | Switch | 显示交互式菜单（由 `generate_terminal_menu.bat` 调用） |

---

## 文件说明

| 文件 | 用途 |
|------|------|
| `wt-context-menu.ps1` | **主脚本** — 自动检测终端、读取 Profile、生成注册表或直接安装/卸载 |
| `generate_terminal_menu.bat` | **启动器** — 双击打开交互式菜单，无需记忆命令行参数 |
| `terminal.ico` | **图标资源** — 部署到本地供右键菜单使用 |
| `wt-context-menu-install.reg` | **安装文件** — 运行脚本后生成，双击导入注册表 |
| `wt-context-menu-remove.reg` | **卸载文件** — 运行脚本后生成，双击导入清除注册表项 |
| `generation_log.txt` | **日志文件** — 记录检测到的终端配置和操作结果 |

---

## 工作原理

```
wt-context-menu.ps1
│
├─ 1. 检测 Windows Terminal 安装路径（通过 App Execution Alias）
├─ 2. 读取 settings.json，解析所有可见 Profile（过滤已卸载 Appx 应用的残留条目）
├─ 3. 识别 Profile 类型（PowerShell / CMD / Git Bash / WSL / MSYS2）
├─ 4. 自动匹配图标资源（支持自定义 icon 字段）
├─ 5. 构建注册表结构（主菜单 + 子菜单）
└─ 6. 输出 .reg 文件 或 直接写入注册表
```

### 注册表结构

```
HKCU\Software\Classes\Directory\shell\OpenWTHere          ← 文件夹图标右键
└─ shell\
   ├─ 000Default          → "默认配置"
   ├─ 001CMD              → "命令提示符"
   ├─ 002PowerShell       → "PowerShell 7"
   ├─ 003Git_Bash         → "Git Bash"
   ├─ 004WSL_Ubuntu-24.04 → "WSL: Ubuntu-24.04"
   └─ ...（以实际检测到的 Profile 为准）

HKCU\Software\Classes\Directory\Background\shell\OpenWTHere ← 空白处右键
└─ shell\
   ├─ 000Default          → "默认配置"
   ├─ 001CMD              → "命令提示符"
   └─ ...（结构与上面相同，命令中的 %1 对应替换为 %V）
```

---

## 常见问题

<details>
<summary><b>右键菜单没有显示</b></summary>

- 确认已成功导入 .reg 文件（导入完成会弹出成功提示）或执行 `-Install`
- 重启**资源管理器**（`taskkill /f /im explorer.exe && start explorer`）或重启电脑
- 检查 **Windows Terminal** 是否已安装：`winget install Microsoft.WindowsTerminal`
- 检查 `wt.exe` 是否在 PATH 中：系统设置 → 应用 → 应用执行别名 → 启用 `wt.exe`
</details>

<details>
<summary><b>某些 Profile 没有出现在菜单中</b></summary>

- 脚本只读取 `settings.json` 中 `"hidden": false` 的 Profile
- 检查 Windows Terminal 设置中该 Profile 是否被隐藏
- 来源为应用商店应用（Appx）的动态 Profile，若对应应用已卸载会被自动跳过（日志显示 `⊘ 跳过失效 Profile`），属于预期行为
- 如果 WSL Profile 缺失但 WSL 已安装，脚本会尝试通过 `wsl -l -q` 自动检测
</details>

<details>
<summary><b>图标显示不正确</b></summary>

- 确保 `terminal.ico` 和脚本在同一目录
- 脚本会自动将图标复制到 `%LOCALAPPDATA%\Microsoft\WindowsApps\terminal.ico`
- Profile 中自定义的 `icon` 字段优先级最高
</details>

<details>
<summary><b>脚本报错 "未检测到 Windows Terminal"</b></summary>

- 确认已从 Microsoft Store 或通过 `winget` 安装 Windows Terminal
- 检查 App Execution Alias 是否启用：系统设置 → 应用 → 应用执行别名
- 对于 LTSC 系统，可能需要手动安装 Windows Terminal
</details>

<details>
<summary><b>卸载后菜单还在</b></summary>

- 运行 `powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1 -Uninstall`
- 或重启资源管理器：`taskkill /f /im explorer.exe && start explorer`
- 如仍未清除，手动检查注册表路径：
  - `HKCU\Software\Classes\Directory\shell\OpenWTHere`
  - `HKCU\Software\Classes\Directory\Background\shell\OpenWTHere`
</details>

---

## 效果预览

右键文件夹或文件夹内部空白处，即可看到「在终端中打开」子菜单：

![终端菜单](https://cdn.jsdelivr.net/gh/dslwind/CDN/images/20250626-terminal-menu.jpg)

---

<p align="center">
  <sub>Built with PowerShell · Windows Terminal Context Menu Utility</sub>
</p>
