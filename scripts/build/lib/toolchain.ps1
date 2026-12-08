function Get-VswhereDefaultPath {
    $root = [Environment]::GetFolderPath('ProgramFilesX86')
    if (-not $root) {
        return ''
    }
    return Join-Path $root 'Microsoft Visual Studio\Installer\vswhere.exe'
}

function Find-VsInstallPath {
    param(
        [Parameter(Mandatory)][string]$VswherePath
    )

    if (-not (Test-Path -LiteralPath $VswherePath)) {
        throw [System.InvalidOperationException]::new(
            "找不到 vswhere：$VswherePath。$([Environment]::NewLine)安装 Visual Studio 生成工具，或在 .env 里填写 VSWHERE_PATH。")
    }

    $found = & $VswherePath -latest -products 'Microsoft.VisualStudio.Product.BuildTools' -property installationPath
    $path = $found | Select-Object -First 1
    if (-not $path) {
        throw [System.InvalidOperationException]::new(
            "未找到可用的生成工具实例。安装时需勾选 C++ 生成工具工作负荷。")
    }

    return ([string]$path).Trim()
}

function Get-VcVarsArch {
    param(
        [Parameter(Mandatory)][string]$Arch
    )

    switch ($Arch) {
        'x86' { return 'x64_x86' }
        'x64' { return 'x64' }
        default {
            throw [System.InvalidOperationException]::new("不支持的架构：$Arch")
        }
    }
}

function Import-VcEnvironment {
    param(
        [Parameter(Mandatory)][string]$InstallPath,
        [Parameter(Mandatory)][string]$Arch
    )

    $vcvarsall = Join-Path $InstallPath 'VC\Auxiliary\Build\vcvarsall.bat'
    if (-not (Test-Path -LiteralPath $vcvarsall)) {
        throw [System.InvalidOperationException]::new("生成工具实例缺少 C++ 工具链：$vcvarsall")
    }

    $vcArch = Get-VcVarsArch -Arch $Arch
    $lines = @(& cmd.exe /c "call `"$vcvarsall`" $vcArch >nul 2>&1 && set")

    if ($lines.Count -eq 0) {
        throw [System.InvalidOperationException]::new("激活 $Arch 编译环境失败：无任何环境输出。")
    }
    if ($LASTEXITCODE -ne 0) {
        throw [System.InvalidOperationException]::new("激活 $Arch 编译环境失败：退出码 $LASTEXITCODE。")
    }

    $applied = 0
    foreach ($line in $lines) {
        $matched = [regex]::Match([string]$line, '^([^=]+)=(.*)$')
        if (-not $matched.Success) {
            continue
        }
        [Environment]::SetEnvironmentVariable($matched.Groups[1].Value, $matched.Groups[2].Value)
        $applied++
    }

    return $applied
}

function Get-ToolDefault {
    param(
        [Parameter(Mandatory)][string]$Name
    )

    $command = Get-Command -Name $Name -ErrorAction SilentlyContinue
    if (-not $command) {
        return ''
    }
    return $command.Source
}
