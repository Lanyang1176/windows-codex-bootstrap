function Get-OmxCommandPath {
    $command = Get-Command omx -ErrorAction SilentlyContinue
    if ($null -ne $command) {
        return $command.Source
    }

    $candidate = Join-Path $env:APPDATA 'npm\omx.cmd'
    if (Test-Path -LiteralPath $candidate) {
        return $candidate
    }

    return $null
}

function Invoke-OmxModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    if (-not (Test-CommandAvailable -Name 'npm')) {
        return New-ModuleResult -Status 'blocked' -Summary 'npm is required for OMX install.' -Error @{ message = 'npm-not-available' }
    }

    $source = $Context.Manifest.sources.omx
    & npm install -g "$($source.npmPackage)@$($source.version)" | Out-Null

    $omxPath = Get-OmxCommandPath
    if ($null -eq $omxPath) {
        return New-ModuleResult -Status 'failed' -Summary 'OMX command not found after install.' -Error @{ message = 'omx-command-missing' }
    }

    Push-Location $Context.Paths.workDir
    try {
        & $omxPath @($source.setupArgs) | Out-Null
        & $omxPath @($source.doctorArgs) | Out-Null
    }
    finally {
        Pop-Location
    }

    $validated = @{
        omxCommand = $omxPath
        workDirOmxState = (Test-Path -LiteralPath (Join-Path $Context.Paths.workDir '.omx\state'))
        userCodexConfig = (Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.codex\config.toml'))
    }

    return New-ModuleResult -Status 'completed' -Summary 'OMX installed and configured.' -Installed @{ version = $source.version } -Validated $validated -Artifacts @{ omxPath = $omxPath }
}
