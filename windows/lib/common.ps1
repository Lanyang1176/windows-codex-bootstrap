Set-StrictMode -Version Latest

function Write-BootstrapLog {
    param(
        [string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')]
        [string]$Level = 'INFO'
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Write-Host "[$timestamp][$Level] $Message"
}

function Ensure-Directory {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Force -Path $Path | Out-Null
    }
}

function Read-JsonFile {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        return $null
    }

    return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -Depth 100
}

function Write-JsonFile {
    param(
        [string]$Path,
        [object]$Value
    )

    $dir = Split-Path -Parent $Path
    Ensure-Directory -Path $dir
    $Value | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $Path -Encoding UTF8
}

function Get-RepoRoot {
    param([string]$ManifestPath)

    return Split-Path -Parent (Split-Path -Parent $ManifestPath)
}

function Resolve-TemplateString {
    param(
        [string]$Value,
        [hashtable]$Map
    )

    $resolved = $Value
    foreach ($key in $Map.Keys) {
        $token = '$' + '{' + $key + '}'
        $resolved = $resolved.Replace($token, $Map[$key])
    }
    return $resolved
}

function Resolve-Placeholders {
    param(
        [object]$Value,
        [hashtable]$Map
    )

    if ($null -eq $Value) { return $null }

    if ($Value -is [string]) {
        return Resolve-TemplateString -Value $Value -Map $Map
    }

    if ($Value -is [pscustomobject]) {
        $hash = @{}
        foreach ($property in $Value.PSObject.Properties) {
            $hash[$property.Name] = Resolve-Placeholders -Value $property.Value -Map $Map
        }
        return $hash
    }

    if ($Value -is [System.Collections.IEnumerable] -and -not ($Value -is [string])) {
        if ($Value -is [System.Collections.IDictionary]) {
            $hash = @{}
            foreach ($key in $Value.Keys) {
                $hash[$key] = Resolve-Placeholders -Value $Value[$key] -Map $Map
            }
            return $hash
        }

        $items = @()
        foreach ($item in $Value) {
            $items += ,(Resolve-Placeholders -Value $item -Map $Map)
        }
        return $items
    }

    return $Value
}

function New-BootstrapContext {
    param([string]$ManifestPath)

    $repoRoot = Get-RepoRoot -ManifestPath $ManifestPath
    $rawManifest = Read-JsonFile -Path $ManifestPath
    if ($null -eq $rawManifest) {
        throw "Manifest not found: $ManifestPath"
    }

    $map = @{
        'REPO_ROOT' = $repoRoot
        'USERPROFILE' = $env:USERPROFILE
        'APPDATA' = $env:APPDATA
        'LOCALAPPDATA' = $env:LOCALAPPDATA
    }

    $resolvedManifest = Resolve-Placeholders -Value $rawManifest -Map $map

    return @{
        RepoRoot = $repoRoot
        ManifestPath = $ManifestPath
        Manifest = $resolvedManifest
        Paths = $resolvedManifest.paths
        Runtime = @{
            StateFile = (Join-Path $resolvedManifest.paths.stateDir 'state.json')
            DoctorFile = (Join-Path $resolvedManifest.paths.stateDir 'doctor.json')
            SmokeFile = (Join-Path $resolvedManifest.paths.stateDir 'smoke-test.json')
        }
    }
}

function Initialize-State {
    param([hashtable]$Context)

    Ensure-Directory -Path $Context.Paths.runtimeRoot
    Ensure-Directory -Path $Context.Paths.stateDir
    Ensure-Directory -Path $Context.Paths.logDir
    Ensure-Directory -Path $Context.Paths.backupDir
    Ensure-Directory -Path $Context.Paths.cacheDir

    if (-not (Test-Path -LiteralPath $Context.Runtime.StateFile)) {
        $state = @{
            schemaVersion = '1.0'
            run = @{
                runId = [guid]::NewGuid().ToString()
                status = 'running'
                startedAt = (Get-Date).ToString('o')
                updatedAt = (Get-Date).ToString('o')
            }
            manifest = @{
                workflowId = $Context.Manifest.workflow.id
                version = $Context.Manifest.workflow.version
                fingerprint = (Get-FileHash -LiteralPath $Context.ManifestPath -Algorithm SHA256).Hash
            }
            modules = @{}
            summary = @{
                coreSuccess = $false
                fullSuccess = $false
            }
        }
        Write-JsonFile -Path $Context.Runtime.StateFile -Value $state
    }
}

function Get-State {
    param([hashtable]$Context)
    return Read-JsonFile -Path $Context.Runtime.StateFile
}

function Save-State {
    param(
        [hashtable]$Context,
        [object]$State
    )

    $State.run.updatedAt = (Get-Date).ToString('o')
    Write-JsonFile -Path $Context.Runtime.StateFile -Value $State
}

function Set-ModuleState {
    param(
        [hashtable]$Context,
        [string]$ModuleId,
        [hashtable]$Result
    )

    $state = Get-State -Context $Context
    Add-Member -InputObject $state.modules -NotePropertyName $ModuleId -NotePropertyValue $Result -Force
    Save-State -Context $Context -State $state
}

function Get-ModuleState {
    param(
        [hashtable]$Context,
        [string]$ModuleId
    )

    $state = Get-State -Context $Context
    if ($state.modules.PSObject.Properties.Name -contains $ModuleId) {
        return $state.modules.$ModuleId
    }
    return $null
}

function Test-CommandAvailable {
    param([string]$Name)

    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Add-UserPathEntry {
    param([string]$Entry)

    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ([string]::IsNullOrWhiteSpace($current)) {
        [Environment]::SetEnvironmentVariable('Path', $Entry, 'User')
        $env:Path = "$Entry;$env:Path"
        return
    }

    $parts = $current.Split(';') | Where-Object { $_ -ne '' }
    if ($parts -notcontains $Entry) {
        $newValue = ($parts + $Entry) -join ';'
        [Environment]::SetEnvironmentVariable('Path', $newValue, 'User')
        $env:Path = "$Entry;$env:Path"
    }
}

function Get-ModuleInvokerName {
    param([string]$ModuleId)

    switch ($ModuleId) {
        '00-preflight' { return 'Invoke-PreflightModule' }
        '01-state-backup' { return 'Invoke-StateBackupModule' }
        '02-prompts-agents' { return 'Invoke-PromptsAgentsModule' }
        '03-skills' { return 'Invoke-SkillsModule' }
        '04-superpowers' { return 'Invoke-SuperpowersModule' }
        '05-omx' { return 'Invoke-OmxModule' }
        '06-feishu' { return 'Invoke-FeishuModule' }
        '07-doctor' { return 'Invoke-DoctorModule' }
        '08-smoke-test' { return 'Invoke-SmokeTestModule' }
        default { throw "Unknown module id: $ModuleId" }
    }
}

function New-ModuleResult {
    param(
        [ValidateSet('completed', 'failed', 'blocked', 'skipped', 'running')]
        [string]$Status,
        [string]$Summary,
        [hashtable]$Artifacts = @{},
        [hashtable]$Detected = @{},
        [hashtable]$Installed = @{},
        [hashtable]$Validated = @{},
        [hashtable]$Error = $null,
        [bool]$RestartRequired = $false
    )

    return @{
        status = $Status
        attempt = 1
        startedAt = (Get-Date).ToString('o')
        endedAt = (Get-Date).ToString('o')
        summary = $Summary
        detected = $Detected
        installed = $Installed
        validated = $Validated
        artifacts = $Artifacts
        error = $Error
        restartRequired = $RestartRequired
    }
}
