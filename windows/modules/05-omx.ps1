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

    $npmBin = Get-UserNpmBinPath
    if ($null -ne $npmBin) {
        Add-UserPathEntry -Entry $npmBin
    }

    $source = $Context.Manifest.sources.omx
    Invoke-CheckedCommand -FilePath 'npm' -Arguments @('install', '-g', "$($source.npmPackage)@$($source.version)") -ErrorMessage 'Failed to install OMX package.'

    $omxPath = Get-OmxCommandPath
    if ($null -eq $omxPath) {
        return New-ModuleResult -Status 'failed' -Summary 'OMX command not found after install.' -Error @{ message = 'omx-command-missing' }
    }

    $versionOutput = (& $omxPath '--version' 2>$null | Select-Object -First 1)

    Push-Location $Context.Paths.workDir
    try {
        Invoke-CheckedCommand -FilePath $omxPath -Arguments @($source.setupArgs) -ErrorMessage 'OMX setup failed.'
        Invoke-CheckedCommand -FilePath $omxPath -Arguments @($source.doctorArgs) -ErrorMessage 'OMX doctor failed.'
    }
    finally {
        Pop-Location
    }

    $validated = @{
        omxCommand = $omxPath
        workDirOmxState = (Test-Path -LiteralPath (Join-Path $Context.Paths.workDir '.omx\state'))
        userCodexConfig = (Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.codex\config.toml'))
        version = $versionOutput
    }

    return New-ModuleResult -Status 'completed' -Summary 'OMX installed and configured.' -Installed @{ requestedVersion = $source.version; actualVersion = $versionOutput } -Validated $validated -Artifacts @{ omxPath = $omxPath; npmBin = $npmBin }
}
