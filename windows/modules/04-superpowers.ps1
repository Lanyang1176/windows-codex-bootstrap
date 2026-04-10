function Invoke-SuperpowersModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    if (-not (Test-CommandAvailable -Name 'git')) {
        return New-ModuleResult -Status 'blocked' -Summary 'Git is required for Superpowers install.' -Error @{ message = 'git-not-available' }
    }

    $source = $Context.Manifest.sources.superpowers
    $clonePath = $source.clonePath
    $targetSkillPath = $source.targetSkillPath
    Ensure-Directory -Path (Split-Path -Parent $clonePath)
    Ensure-Directory -Path (Split-Path -Parent $targetSkillPath)

    Sync-GitRepo -RepoUrl $source.repo -Ref $source.ref -TargetPath $clonePath

    if (Test-Path -LiteralPath $targetSkillPath) {
        Remove-Item -LiteralPath $targetSkillPath -Recurse -Force
    }

    $sourceSkills = Join-Path $clonePath 'skills'
    if (-not (Test-Path -LiteralPath $sourceSkills)) {
        return New-ModuleResult -Status 'failed' -Summary 'Superpowers skills directory missing after sync.' -Error @{ message = 'superpowers-skills-dir-missing' }
    }

    try {
        New-Item -ItemType Junction -Path $targetSkillPath -Target $sourceSkills | Out-Null
        $mode = 'junction'
    }
    catch {
        Copy-Item -LiteralPath $sourceSkills -Destination $targetSkillPath -Recurse -Force
        $mode = 'copy'
    }

    $brainstorming = Join-Path $targetSkillPath 'brainstorming\SKILL.md'
    if (-not (Test-Path -LiteralPath $brainstorming)) {
        return New-ModuleResult -Status 'failed' -Summary 'Superpowers install verification failed.' -Error @{ message = 'superpowers-missing-skill' }
    }

    $head = Get-GitHeadHash -RepoPath $clonePath
    return New-ModuleResult -Status 'completed' -Summary 'Superpowers installed.' -Installed @{ ref = $source.ref; head = $head; mode = $mode } -Artifacts @{ clonePath = $clonePath; targetSkillPath = $targetSkillPath } -Validated @{ restartRequired = $true; visibleSkill = $brainstorming } -RestartRequired $true
}
