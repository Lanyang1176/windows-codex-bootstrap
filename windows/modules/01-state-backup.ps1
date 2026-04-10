function Invoke-StateBackupModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    Ensure-Directory -Path $Context.Paths.stateDir
    Ensure-Directory -Path $Context.Paths.logDir
    Ensure-Directory -Path $Context.Paths.backupDir

    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backupRoot = Join-Path $Context.Paths.backupDir $timestamp
    Ensure-Directory -Path $backupRoot

    $artifacts = @{}
    $candidates = @(
        (Join-Path $Context.Paths.workDir 'AGENTS.md'),
        (Join-Path $env:USERPROFILE '.codex\config.toml'),
        (Join-Path $env:USERPROFILE '.lark-cli\config.json')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            $name = Split-Path -Leaf $candidate
            $target = Join-Path $backupRoot $name
            Copy-Item -LiteralPath $candidate -Destination $target -Force
            $artifacts[$candidate] = $target
        }
    }

    return New-ModuleResult -Status 'completed' -Summary 'State and backups initialized.' -Artifacts $artifacts
}
