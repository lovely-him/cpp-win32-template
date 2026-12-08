# cpp-win32-template

Windows 11 上的 32 位 / 64 位 C++ 工程模板。全部通过命令行脚本驱动，不依赖 Visual Studio IDE 的项目向导，不生成 `.sln` / `.vcxproj`。

## 组成

| 层 | 用什么 |
| --- | --- |
| 编译器 | MSVC（来自 Visual Studio 生成工具，Workload：使用 C++ 的桌面生成工具） |
| 构建系统 | CMake + Ninja |
| 测试 | CTest |
| 调试 | VS Code 的 `cppvsdbg`（由 `ms-vscode.cpptools` 扩展提供） |
| 入口脚本 | PowerShell 7 |

## 前置

- PowerShell 7（`pwsh`）
- Visual Studio 生成工具，含 C++ 生成工具工作负荷
- CMake（需带 `ctest`）
- Ninja
- VS Code 扩展：`ms-vscode.cpptools`

缺任何一项时，脚本会打印安装提示并以非 0 退出，不会自行安装。

## 用法

```powershell
.\scripts\build\build.ps1 -Arch x86 -Config Release -Target all
```

| 参数 | 取值 |
| --- | --- |
| `-Arch` | `x86`（默认）、`x64` |
| `-Config` | `Debug`、`Release`（默认） |
| `-Target` | `configure`、`build`、`test`、`package`、`all`（默认） |

`-Target` 是累积式的：`build` 含配置，`test` 含配置与编译，`package` 含配置、编译、测试、打包。

产物位置：

- 编译结果：`build\<架构>-<配置>\bin\`
- 打包结果：`dist\app-<架构>-<配置>.zip`

编辑器内：`Ctrl+Shift+B` 走同一个脚本；`F5` 用 `cppvsdbg` 调试 x86 / x64。

配置成功后脚本会把 `compile_commands.json` 复制到工程根，C/C++ 扩展据此获得每个源文件的真实编译参数（宏与 include 目录）。切换架构或配置后重新构建一次即可同步。

## 配置来源

本机相关的值不放代码里。脚本按固定顺序取值：**命令行参数 > `.env` > 自动探测 > 报错**。

`.env` 与 `.env.example` 位于 `scripts/build/`，谁用谁持有。首次使用：

```powershell
Copy-Item .\scripts\build\.env.example .\scripts\build\.env
```

各项留空即表示自动探测：

| 键 | 含义 |
| --- | --- |
| `VSWHERE_PATH` | `vswhere.exe` 路径 |
| `VS_INSTALL_PATH` | 生成工具实例根目录 |
| `CMAKE_EXE` | `cmake.exe` 路径 |
| `NINJA_EXE` | `ninja.exe` 路径 |

编译环境（`PATH` / `INCLUDE` / `LIB`）由脚本调用 `vcvarsall.bat` 后注入**当前进程**，并用 `x64_x86` 交叉编译出 32 位目标。系统与用户级环境变量不会被修改。

## 架构

Ninja 是单配置生成器，`architecture` 字段对它无效。32 位 / 64 位完全由激活的 `vcvarsall` 参数决定，因此每个架构与配置各有独立构建目录。

`CMakePresets.json` 里每个预设都带 `EXPECT_PTR_SIZE`，`CMakeLists.txt` 会校验实际指针大小；不一致时配置阶段直接失败，避免误建成另一种位宽。

## 目录

```
scripts/build/          构建命令：入口 build.ps1，辅助代码在 lib/
src/                    应用与静态资源
src/mylib/              动态库示例
tests/                  CTest 用例
.vscode/                编辑器任务与调试配置
```

## 新增命令

新的命令行工具放 `scripts/<名字>/<名字>.ps1`，专属辅助代码放 `scripts/<名字>/lib/`，本机配置放 `scripts/<名字>/.env`。
