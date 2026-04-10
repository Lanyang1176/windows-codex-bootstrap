param(
    [string]$ManifestPath = (Join-Path $PSScriptRoot 'manifest.json'),
    [string[]]$OnlyModules = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'lib/common.ps1')
. (Join-Path $PSScriptRoot 'modules/00-preflight.ps1')
. (Join-Path $PSScriptRoot 'modules/01-state-backup.ps1')
. (Join-Path $PSScriptRoot 'modules/02-prompts-agents.ps1')
. (Join-Path $PSScriptRoot 'modules/03-skills.ps1')
. (Join-Path $PSScriptRoot 'modules/04-superpowers.ps1')
. (Join-Path $PSScriptRoot 'modules/05-omx.ps1')
. (Join-Path $PSScriptRoot 'modules/06-feishu.ps1')
. (Join-Path $PSScriptRoot 'modules/07-doctor.ps1')
. (Join-Path $PSScriptRoot 'modules/08-smoke-test.ps1')

$context = New-BootstrapContext -ManifestPath $ManifestPath
Initialize-State -Context $context

Write-BootstrapLog -Message "Bootstrap start: $($context.Manifest.workflow.id)@$($context.Manifest.workflow.version)"

try {
    foreach ($module in $context.Manifest.modules) {
        if (-not $module.enabled) {
            $skipped = New-ModuleResult -Status 'skipped' -Summary 'Module disabled in manifest.'
            Set-ModuleState -Context $context -ModuleId $module.id -Result $skipped
            continue
        }

        if ($OnlyModules.Count -gt 0 -and $OnlyModules -notcontains $module.id) {
            continue
        }

        foreach ($dependency in $module.dependsOn) {
            $dependencyState = Get-ModuleState -Context $context -ModuleId $dependency
            if ($null -eq $dependencyState -or $dependencyState.status -ne 'completed') {
                $blocked = New-ModuleResult -Status 'blocked' -Summary "Dependency not completed: $dependency"
                Set-ModuleState -Context $context -ModuleId $module.id -Result $blocked
                throw "Module blocked: $($module.id) depends on $dependency"
            }
        }

        Write-BootstrapLog -Message "Running module: $($module.id)"
        $attempt = Mark-ModuleRunning -Context $context -ModuleId $module.id
        $invoker = Get-ModuleInvokerName -ModuleId $module.id
        $result = & $invoker -Context $context -Module $module
        $result.attempt = $attempt
        Set-ModuleState -Context $context -ModuleId $module.id -Result $result

        if ($result.status -eq 'failed' -or $result.status -eq 'blocked') {
            throw "Module failed: $($module.id) - $($result.summary)"
        }
    }
}
catch {
    $failedState = Get-State -Context $context
    $failedState.run.status = 'failed'
    Save-State -Context $context -State $failedState
    Write-BootstrapLog -Level 'ERROR' -Message $_.Exception.Message
    throw
}

$finalState = Get-State -Context $context
$finalState.run.status = 'completed'

$coreModules = @($context.Manifest.successCriteria.core)
$fullModules = @($context.Manifest.successCriteria.full)

$coreSuccess = $true
foreach ($moduleId in $coreModules) {
    if ($moduleId -match ':') {
        continue
    }
    if ($finalState.modules.$moduleId.status -ne 'completed') {
        $coreSuccess = $false
    }
}

$fullSuccess = $coreSuccess
foreach ($moduleId in $fullModules) {
    if ($moduleId -match ':') {
        continue
    }
    if ($finalState.modules.$moduleId.status -ne 'completed') {
        $fullSuccess = $false
    }
}

$finalState.summary.coreSuccess = $coreSuccess
$finalState.summary.fullSuccess = $fullSuccess
Save-State -Context $context -State $finalState

Write-BootstrapLog -Message "Bootstrap finished. CoreSuccess=$coreSuccess FullSuccess=$fullSuccess"
