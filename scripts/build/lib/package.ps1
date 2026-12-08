function New-Distribution {
    param(
        [Parameter(Mandatory)][string]$StageDir,
        [Parameter(Mandatory)][string]$OutputDir,
        [Parameter(Mandatory)][string]$Arch,
        [Parameter(Mandatory)][string]$Config
    )

    if (-not (Test-Path -LiteralPath $StageDir)) {
        throw [System.InvalidOperationException]::new("暂存目录不存在：$StageDir")
    }

    $artifacts = @(Get-ChildItem -LiteralPath $StageDir -Recurse -File)

    if ($artifacts.Count -eq 0) {
        throw [System.InvalidOperationException]::new("暂存目录里没有可打包的文件：$StageDir")
    }

    if (-not (Test-Path -LiteralPath $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }

    $zipPath = Join-Path $OutputDir ('app-{0}-{1}.zip' -f $Arch, $Config.ToLower())
    if (Test-Path -LiteralPath $zipPath) {
        Remove-Item -LiteralPath $zipPath -Force
    }

    Compress-Archive -Path (Join-Path $StageDir '*') -DestinationPath $zipPath -CompressionLevel Optimal
    return $zipPath
}
