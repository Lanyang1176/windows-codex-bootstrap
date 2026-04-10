function Invoke-DoctorModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $state = Get-State -Context $Context
    $report = [ordered]@{
        workflow = $Context.Manifest.workflow
        generatedAt = (Get-Date).ToString('o')
        modules = $state.modules
        checks = [ordered]@{
            git = (Test-CommandAvailable -Name 'git')
            npm = (Test-CommandAvailable -Name 'npm')
            workDir = (Test-Path -LiteralPath $Context.Paths.workDir)
            codexConfig = (Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.codex\config.toml'))
            feishuConfig = (Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.lark-cli\config.json'))
        }
    }

    Write-JsonFile -Path $Context.Runtime.DoctorFile -Value $report
    return New-ModuleResult -Status 'completed' -Summary 'Doctor report written.' -Artifacts @{ doctorFile = $Context.Runtime.DoctorFile }
}
