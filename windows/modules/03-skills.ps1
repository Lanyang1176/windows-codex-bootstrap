function Sync-GitRepo {
    param(
        [string]$RepoUrl,
        [string]$Ref,
        [string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        & git clone --branch $Ref --depth 1 $RepoUrl $TargetPath | Out-Null
        return
    }

    & git -C $TargetPath fetch --depth 1 origin $Ref | Out-Null
    & git -C $TargetPath checkout $Ref | Out-Null
    & git -C $TargetPath pull --ff-only origin $Ref | Out-Null
}

function Invoke-SkillsModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $curated = Read-JsonFile -Path (Join-Path $Context.RepoRoot 'skills/curated-list.json')
    $resolved = Resolve-Placeholders -Value $curated -Map @{
        'REPO_ROOT' = $Context.RepoRoot
        'USERPROFILE' = $env:USERPROFILE
        'APPDATA' = $env:APPDATA
        'LOCALAPPDATA' = $env:LOCALAPPDATA
    }

    Ensure-Directory -Path $resolved.cacheDir
    Ensure-Directory -Path $resolved.targetRoot

    $installed = @()
    $sourcesInstalled = @{}

    foreach ($source in $resolved.sources) {
        $repoCache = Join-Path $resolved.cacheDir $source.id
        Sync-GitRepo -RepoUrl $source.repo -Ref $source.ref -TargetPath $repoCache
        $sourcesInstalled[$source.id] = @{
            repo = $source.repo
            ref = $source.ref
            head = (Get-GitHeadHash -RepoPath $repoCache)
        }

        foreach ($item in $source.items) {
            $sourceDir = Join-Path $repoCache (Join-Path $source.basePath $item)
            if (-not (Test-Path -LiteralPath $sourceDir)) {
                return New-ModuleResult -Status 'failed' -Summary "Skill source missing: $item" -Error @{ message = 'missing-skill-source'; item = $item }
            }

            $targetDir = Join-Path $resolved.targetRoot $item
            if (Test-Path -LiteralPath $targetDir) {
                Remove-Item -LiteralPath $targetDir -Recurse -Force
            }
            Copy-Item -LiteralPath $sourceDir -Destination $targetDir -Recurse -Force

            if (-not (Test-Path -LiteralPath (Join-Path $targetDir 'SKILL.md'))) {
                return New-ModuleResult -Status 'failed' -Summary "SKILL.md missing after install: $item" -Error @{ message = 'missing-skill-md'; item = $item }
            }

            $installed += $item
        }
    }

    return New-ModuleResult -Status 'completed' -Summary 'Curated skills installed.' -Artifacts @{ installedSkills = $installed; sources = $sourcesInstalled } -Validated @{ skillCount = $installed.Count; targetRoot = $resolved.targetRoot }
}
