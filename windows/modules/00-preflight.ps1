function Invoke-PreflightModule {
    param(
        [hashtable]$Context,
        [object]$Module
    )

    $os = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()

    $detected = @{
        os = $os
        arch = $arch
        gitAvailable = (Test-CommandAvailable -Name 'git')
        npmAvailable = (Test-CommandAvailable -Name 'npm')
        wingetAvailable = (Test-CommandAvailable -Name 'winget')
    }

    if (-not $os.ToLowerInvariant().Contains('windows')) {
        return New-ModuleResult -Status 'failed' -Summary 'This bootstrap only supports Windows.' -Detected $detected -Error @{ message = 'non-windows-platform' }
    }

    if ($arch -notin @('x64', 'amd64')) {
        return New-ModuleResult -Status 'failed' -Summary 'This bootstrap only supports amd64.' -Detected $detected -Error @{ message = 'unsupported-arch' }
    }

    Ensure-Directory -Path $Context.Paths.workDir

    $validated = @{
        workDirWritable = $true
    }

    return New-ModuleResult -Status 'completed' -Summary 'Preflight passed.' -Detected $detected -Validated $validated
}
