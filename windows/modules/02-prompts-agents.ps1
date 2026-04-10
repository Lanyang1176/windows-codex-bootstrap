function Invoke-PromptsAgentsModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $promptTarget = Join-Path $Context.Paths.workDir '.bootstrap-prompts'
    Ensure-Directory -Path $promptTarget

    Copy-Item -LiteralPath (Join-Path $Context.RepoRoot 'prompts/base.md') -Destination (Join-Path $promptTarget 'base.md') -Force
    Copy-Item -LiteralPath (Join-Path $Context.RepoRoot 'prompts/office.md') -Destination (Join-Path $promptTarget 'office.md') -Force

    $agentsPath = Join-Path $Context.Paths.workDir 'AGENTS.md'
    if ((-not (Test-Path -LiteralPath $agentsPath)) -or $Context.Manifest.policies.overwriteWorkDirAgents) {
        Copy-Item -LiteralPath (Join-Path $Context.RepoRoot 'templates/AGENTS.md') -Destination $agentsPath -Force
    }

    $validated = @{
        promptsInstalled = (Test-Path -LiteralPath (Join-Path $promptTarget 'base.md'))
        agentsInstalled = (Test-Path -LiteralPath $agentsPath)
    }

    return New-ModuleResult -Status 'completed' -Summary 'Prompts and AGENTS installed.' -Validated $validated -Artifacts @{
        promptTarget = $promptTarget
        agentsPath = $agentsPath
    }
}
