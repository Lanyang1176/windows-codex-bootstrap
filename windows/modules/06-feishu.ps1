function Get-LarkCliCommandPath {
    param([string]$BinaryPath)

    $command = Get-Command lark-cli -ErrorAction SilentlyContinue
    if ($null -ne $command) {
        return $command.Source
    }

    if (Test-Path -LiteralPath $BinaryPath) {
        return $BinaryPath
    }

    return $null
}

function Invoke-FeishuModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $source = $Context.Manifest.sources.feishu
    $installDir = $source.installDir
    $binaryPath = $source.binaryPath
    $zipPath = Join-Path $Context.Paths.cacheDir 'lark-cli.zip'
    $extractDir = Join-Path $Context.Paths.cacheDir 'lark-cli-extract'

    Ensure-Directory -Path $installDir
    Ensure-Directory -Path $extractDir

    if (-not (Test-Path -LiteralPath $binaryPath)) {
        Invoke-WebRequest -Uri $source.downloadUrl -OutFile $zipPath
        Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force
        $downloadedBinary = Get-ChildItem -LiteralPath $extractDir -Filter 'lark-cli.exe' -Recurse | Select-Object -First 1
        if ($null -eq $downloadedBinary) {
            return New-ModuleResult -Status 'failed' -Summary 'Unable to locate lark-cli.exe in extracted archive.' -Error @{ message = 'lark-binary-missing' }
        }
        Copy-Item -LiteralPath $downloadedBinary.FullName -Destination $binaryPath -Force
        Add-UserPathEntry -Entry $installDir
    }

    $larkPath = Get-LarkCliCommandPath -BinaryPath $binaryPath
    if ($null -eq $larkPath) {
        return New-ModuleResult -Status 'failed' -Summary 'lark-cli is not available after install.' -Error @{ message = 'lark-command-missing' }
    }

    Ensure-Directory -Path $source.configDir

    $appId = $source.appId
    $secretEnvVar = $source.appSecretEnvVar
    $secretValue = [Environment]::GetEnvironmentVariable($secretEnvVar)

    if (-not [string]::IsNullOrWhiteSpace($appId) -and -not [string]::IsNullOrWhiteSpace($secretValue)) {
        $secretValue | & $larkPath config init --app-id $appId --app-secret-stdin --brand $source.brand | Out-Null
    }
    else {
        Write-BootstrapLog -Level 'WARN' -Message 'Feishu app config is incomplete; config init skipped.'
    }

    if ($source.interactiveAuth) {
        Write-BootstrapLog -Message 'Feishu auth requires user interaction. Complete browser / SSO flow now.'
        & $larkPath auth login
        & $larkPath auth status | Out-Null
    }

    $validated = @{
        binaryPath = $larkPath
        configPresent = (Test-Path -LiteralPath (Join-Path $source.configDir 'config.json'))
    }

    if ($source.interactiveAuth -and -not $validated.configPresent) {
        return New-ModuleResult -Status 'failed' -Summary 'Feishu auth/config validation failed.' -Validated $validated -Error @{ message = 'feishu-config-or-auth-failed' }
    }

    return New-ModuleResult -Status 'completed' -Summary 'Feishu CLI installed and configured.' -Artifacts @{ larkPath = $larkPath } -Validated $validated
}
