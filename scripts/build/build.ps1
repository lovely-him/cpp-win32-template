[CmdletBinding()]
param(
    [ValidateSet('x86', 'x64')][string]$Arch = 'x86',
    [ValidateSet('Debug', 'Release')][string]$Config = 'Release',
    [ValidateSet('configure', 'build', 'test', 'package', 'all')][string]$Target = 'all',
    [string]$CMakeExe = '',
    [string]$NinjaExe = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:CommandRoot = $PSScriptRoot
$script:ProjectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

. (Join-Path $CommandRoot 'lib\config.ps1')
. (Join-Path $CommandRoot 'lib\toolchain.ps1')
. (Join-Path $CommandRoot 'lib\package.ps1')

function Invoke-Step {
    param(
        [Parameter(Mandatory)][string]$Text
    )

    Write-Host ''
    Write-Host "== $Text" -ForegroundColor Cyan
}

function Invoke-Native {
    param(
        [Parameter(Mandatory)][string]$Exe,
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][string]$What
    )

    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw [System.InvalidOperationException]::new("$What 失败：退出码 $LASTEXITCODE。")
    }
}

function Main {
    $settings = Read-DotEnv -Path (Join-Path $CommandRoot '.env')

    $vswhere = Resolve-Setting -Name 'VSWHERE_PATH' -Config $settings `
        -Default (Get-VswhereDefaultPath) `
        -Remedy '安装 Visual Studio 生成工具，或在 .env 里填写 VSWHERE_PATH。'

    $installPath = ''
    if ($settings.ContainsKey('VS_INSTALL_PATH')) {
        $installPath = [string]$settings['VS_INSTALL_PATH']
    }
    if (-not $installPath) {
        $installPath = Find-VsInstallPath -VswherePath $vswhere
    }
    if (-not (Test-Path -LiteralPath $installPath)) {
        throw [System.InvalidOperationException]::new("生成工具路径不存在：$installPath")
    }

    $cmake = Resolve-Setting -Name 'CMAKE_EXE' -Config $settings -FromCommandLine $CMakeExe `
        -Default (Get-ToolDefault -Name 'cmake') `
        -Remedy '安装 CMake 并确保 cmake 在 PATH 中，或在 .env 里填写 CMAKE_EXE。'
    $ninja = Resolve-Setting -Name 'NINJA_EXE' -Config $settings -FromCommandLine $NinjaExe `
        -Default (Get-ToolDefault -Name 'ninja') `
        -Remedy '安装 Ninja 并确保 ninja 在 PATH 中，或在 .env 里填写 NINJA_EXE。'

    if (-not (Test-Path -LiteralPath $cmake)) {
        throw [System.InvalidOperationException]::new("cmake 路径不存在：$cmake")
    }
    if (-not (Test-Path -LiteralPath $ninja)) {
        throw [System.InvalidOperationException]::new("ninja 路径不存在：$ninja")
    }

    $ctest = Join-Path (Split-Path -Parent $cmake) 'ctest.exe'
    if (-not (Test-Path -LiteralPath $ctest)) {
        throw [System.InvalidOperationException]::new("找不到与 cmake 同目录的 ctest：$ctest")
    }

    $preset = '{0}-{1}' -f $Arch.ToLower(), $Config.ToLower()
    $binaryDir = Join-Path (Join-Path $ProjectRoot 'build') $preset

    Write-Host "工程 : $ProjectRoot"
    Write-Host "预设 : $preset"
    Write-Host "产物 : $binaryDir"

    Invoke-Step "激活 $Arch 编译环境"
    $applied = Import-VcEnvironment -InstallPath $installPath -Arch $Arch
    Write-Host "已注入 $applied 个环境变量，仅对当前进程有效"

    $env:PATH = (Split-Path -Parent $ninja) + ';' + $env:PATH

    Push-Location -LiteralPath $ProjectRoot
    try {
        Invoke-Step '配置'
        Invoke-Native -Exe $cmake -Arguments @('--preset', $preset) -What '配置'

        $compileDb = Join-Path $binaryDir 'compile_commands.json'
        if (Test-Path -LiteralPath $compileDb) {
            Copy-Item -LiteralPath $compileDb -Destination (Join-Path $ProjectRoot 'compile_commands.json') -Force
        }

        if ($Target -ne 'configure') {
            Invoke-Step '编译'
            Invoke-Native -Exe $cmake -Arguments @('--build', '--preset', $preset) -What '编译'
        }

        if ($Target -eq 'test' -or $Target -eq 'package' -or $Target -eq 'all') {
            Invoke-Step '测试'
            Invoke-Native -Exe $ctest -Arguments @('--preset', $preset) -What '测试'
        }

        if ($Target -eq 'package' -or $Target -eq 'all') {
            Invoke-Step '打包'
            $stageDir = Join-Path $binaryDir 'stage'
            if (Test-Path -LiteralPath $stageDir) {
                Remove-Item -LiteralPath $stageDir -Recurse -Force
            }
            Invoke-Native -Exe $cmake -Arguments @('--install', $binaryDir, '--prefix', $stageDir) -What '暂存'
            $zipPath = New-Distribution -StageDir $stageDir `
                -OutputDir (Join-Path $ProjectRoot 'dist') `
                -Arch $Arch -Config $Config
            Write-Host "已生成 $zipPath"
        }
    }
    finally {
        Pop-Location
    }

    Write-Host ''
    Write-Host "完成：$preset / $Target" -ForegroundColor Green
}

try {
    Main
    $exitCode = 0
}
catch {
    Write-Host ''
    Write-Host "失败：$($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 1
}

exit $exitCode
