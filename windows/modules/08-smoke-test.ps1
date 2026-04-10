function Invoke-SmokeTestModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $state = Get-State -Context $Context

    $coreChecks = [ordered]@{
        promptsAgents = ($state.modules.'02-prompts-agents'.status -eq 'completed')
        skills = ($state.modules.'03-skills'.status -eq 'completed')
        superpowers = ($state.modules.'04-superpowers'.status -eq 'completed')
        omx = ($state.modules.'05-omx'.status -eq 'completed')
    }

    $fullChecks = [ordered]@{
        feishu = ($state.modules.'06-feishu'.status -eq 'completed')
    }

    $report = [ordered]@{
        generatedAt = (Get-Date).ToString('o')
        core = $coreChecks
        full = $fullChecks
        corePassed = -not ($coreChecks.Values -contains $false)
        fullPassed = (-not ($coreChecks.Values -contains $false)) -and (-not ($fullChecks.Values -contains $false))
    }

    Write-JsonFile -Path $Context.Runtime.SmokeFile -Value $report
    return New-ModuleResult -Status 'completed' -Summary 'Smoke test report written.' -Artifacts @{ smokeFile = $Context.Runtime.SmokeFile } -Validated @{ corePassed = $report.corePassed; fullPassed = $report.fullPassed }
}
