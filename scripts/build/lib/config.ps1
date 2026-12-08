function Read-DotEnv {
    param(
        [Parameter(Mandatory)][string]$Path
    )

    $values = @{}
    if (-not (Test-Path -LiteralPath $Path)) {
        return $values
    }

    foreach ($line in Get-Content -LiteralPath $Path -Encoding utf8) {
        $text = $line.Trim()
        if (-not $text -or $text.StartsWith('#')) {
            continue
        }
        $split = $text.IndexOf('=')
        if ($split -lt 1) {
            continue
        }
        $key = $text.Substring(0, $split).Trim()
        $value = $text.Substring($split + 1).Trim()
        if ($value) {
            $values[$key] = $value
        }
    }

    return $values
}

function Resolve-Setting {
    param(
        [Parameter(Mandatory)][string]$Name,
        [hashtable]$Config = @{},
        [string]$FromCommandLine,
        [string]$Default,
        [Parameter(Mandatory)][string]$Remedy
    )

    if ($FromCommandLine) {
        return $FromCommandLine
    }
    if ($Config.ContainsKey($Name) -and $Config[$Name]) {
        return [string]$Config[$Name]
    }
    if ($Default) {
        return $Default
    }

    throw [System.InvalidOperationException]::new("缺少配置 $Name。$Remedy")
}
