# TerminalMenu - 右键菜单添加工具

为 Windows Terminal 用户量身打造的注册表生成器，在资源管理器右键文件夹（或文件夹空白处）即可启动指定终端。

## 功能支持

- 同时支持文件夹图标右键菜单和文件夹空白处右键菜单
- 自动检测 Windows Terminal 安装路径（兼容 LTSC 精简版）
- 自动检测 Windows Terminal Preview 版配置路径
- 读取 settings.json 自动识别所有可见 Profile
- 智能匹配终端图标（PowerShell、CMD、Git Bash、WSL）
- 支持 Profile 中自定义的 icon 字段
- 生成安装用和卸载用的 .reg 文件，手动双击导入即可
- **直接安装/卸载**：通过 `-Install` / `-Uninstall` 参数直接操作注册表
- **干运行模式**：`-WhatIf` 参数预览变更而不实际执行
- **自定义菜单名称**：`-MenuVerb` 参数自定义右键菜单显示文字
- **静默模式**：`-Silent` 参数适合自动化脚本调用
- **错误回滚**：直接安装失败时自动清理已写入的注册表项
- 兼容 Windows PowerShell 5.1 和 PowerShell 7

## 使用方法

### 方式一：生成 .reg 文件（推荐新手使用）

1. **运行脚本**

   双击 `generate_terminal_menu.bat`，或运行：

   ```powershell
   powershell -ExecutionPolicy Bypass -File wt-context-menu.ps1
   ```

   会在当前目录生成 `wt-context-menu-install.reg` 和 `wt-context-menu-remove.reg`

2. **导入注册表**

   双击 `wt-context-menu-install.reg` 导入（需管理员权限）

3. **验证效果**

   右键文件夹或文件夹内部空白处 → 「在终端中打开」

4. **卸载右键菜单**

   双击 `wt-context-menu-remove.reg` 导入即可移除

### 方式二：直接安装/卸载（推荐进阶用户）

```powershell
# 直接安装（自动请求管理员权限）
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

## 参数说明

| 参数 | 类型 | 说明 |
|------|------|------|
| `-OutputDir` | String | 输出目录（默认脚本所在目录） |
| `-Install` | Switch | 直接写入注册表（需管理员权限，自动提权） |
| `-Uninstall` | Switch | 直接移除注册表项（需管理员权限，自动提权） |
| `-WhatIf` | Switch | 干运行模式，仅预览将要执行的变更 |
| `-MenuVerb` | String | 自定义右键菜单显示名称（默认"在终端中打开"） |
| `-Silent` | Switch | 静默模式，不等待用户按键，适合自动化 |

## 文件说明

| 文件 | 用途 |
|------|------|
| `wt-context-menu.ps1` | 主脚本，自动检测终端并生成注册表文件或直接安装 |
| `generate_terminal_menu.bat` | 启动器，调用 PowerShell 运行主脚本 |
| `wt-context-menu-install.reg` | 生成的安装用注册表文件 |
| `wt-context-menu-remove.reg` | 生成的卸载用注册表文件 |
| `generation_log.txt` | 生成日志，记录检测到的终端和操作结果 |

## 效果预览

右键文件夹或文件夹内部空白处：

![终端菜单](https://cdn.jsdelivr.net/gh/dslwind/CDN/images/20250626-terminal-menu.jpg)
