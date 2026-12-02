# Offline installer for Windows PowerShell 5.1 and PowerShell 7+.
[CmdletBinding()]
param(
    [ValidateSet('codex', 'claude', 'both')]
    [string]$Target = 'both',
    [string]$Project,
    [string]$CodexDir,
    [string]$ClaudeDir,
    [switch]$DryRun,
    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$skillName = 'warren-buffett'
$packageDir = [System.IO.Path]::GetFullPath($PSScriptRoot)
$payloadDir = Join-Path $packageDir $skillName

if ($Help) {
    @'
Warren Buffett Skill - offline installer

powershell.exe -NoProfile -File .\install.ps1 [options]
  -Target codex|claude|both   Products to install into (default: both)
  -Project DIRECTORY        Install into this existing project only
  -CodexDir DIRECTORY       Override the Codex skills parent directory
  -ClaudeDir DIRECTORY      Override the Claude skills parent directory
  -DryRun                   Verify checksums and show paths; change nothing
  -Help                     Show this help

Personal defaults: ~\.agents\skills and ~\.claude\skills
The warren-buffett folder is added beneath each skills parent directory.
Existing versions are backed up outside the scanned skills directory.
'@ | Write-Host
    exit 0
}

function Get-AbsolutePath([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { throw 'An empty destination path is not allowed.' }
    if (-not [System.IO.Path]::IsPathRooted($Path)) {
        $Path = Join-Path (Get-Location).ProviderPath $Path
    }
    $full = [System.IO.Path]::GetFullPath($Path)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full -eq $root) { return $root }
    return $full.TrimEnd([char[]]@('\', '/'))
}

function Assert-PlainPath([string]$Path, [bool]$MustBeDirectory = $true) {
    $current = [System.IO.Path]::GetFullPath($Path)
    $first = $true
    while (-not [string]::IsNullOrEmpty($current)) {
        if (Test-Path -LiteralPath $current) {
            $item = Get-Item -LiteralPath $current -Force
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Path contains a symlink, junction, or reparse point: $current. Use its direct physical path."
            }
            if ((-not $first -or $MustBeDirectory) -and -not $item.PSIsContainer) {
                throw "A destination path component is not a directory: $current"
            }
        } else {
            # Get-Item can expose a dangling reparse point that Test-Path omits.
            $item = Get-Item -LiteralPath $current -Force -ErrorAction SilentlyContinue
            if ($null -ne $item -and ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Path contains a dangling reparse point: $current"
            }
        }
        $first = $false
        $parent = [System.IO.Path]::GetDirectoryName($current)
        if ($parent -eq $current) { break }
        $current = $parent
    }
}

function Get-RegularTreeFiles([string]$Root) {
    Assert-PlainPath $Root
    $queue = New-Object 'System.Collections.Generic.Queue[string]'
    $queue.Enqueue($Root)
    while ($queue.Count -gt 0) {
        $directory = $queue.Dequeue()
        foreach ($item in @(Get-ChildItem -LiteralPath $directory -Force)) {
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Skill contains a symlink, junction, or reparse point: $($item.FullName)"
            }
            if ($item.PSIsContainer) { $queue.Enqueue($item.FullName) }
            elseif ($item -is [System.IO.FileInfo]) { Write-Output $item.FullName }
            else { throw "Skill contains a non-regular file: $($item.FullName)" }
        }
    }
}

function Test-SameTree([string]$Source, [string]$Destination) {
    if (-not (Test-Path -LiteralPath $Destination -PathType Container)) { return $false }
    $sourceFiles = @(Get-RegularTreeFiles $Source)
    $destinationFiles = @(Get-RegularTreeFiles $Destination)
    if ($sourceFiles.Count -ne $destinationFiles.Count) { return $false }
    foreach ($file in $sourceFiles) {
        $relative = $file.Substring($Source.Length).TrimStart([char[]]@('\', '/'))
        $other = Join-Path $Destination $relative
        if (-not (Test-Path -LiteralPath $other -PathType Leaf)) { return $false }
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $other -Algorithm SHA256).Hash) {
            return $false
        }
    }
    return $true
}

try {
    if (-not (Test-Path -LiteralPath (Join-Path $payloadDir 'SKILL.md') -PathType Leaf)) {
        throw "Missing payload: $payloadDir. Extract the complete release first."
    }
    $sourceFiles = @(Get-RegularTreeFiles $payloadDir)
    $manifestPath = Join-Path $packageDir 'SHA256SUMS'
    Assert-PlainPath $manifestPath $false
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw 'SHA256SUMS is missing. Extract the complete release first.'
    }
    Write-Host 'Verifying release checksums...'
    $verified = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $fileCount = 0
    foreach ($line in [System.IO.File]::ReadAllLines($manifestPath, [System.Text.Encoding]::UTF8)) {
        if ([string]::IsNullOrEmpty($line)) { continue }
        if ($line -notmatch '^([a-fA-F0-9]{64})  (.+)$') { throw 'Malformed SHA256SUMS entry.' }
        $expected = $Matches[1]
        $relative = $Matches[2]
        if ([System.IO.Path]::IsPathRooted($relative) -or $relative -match '[\\:\r\n\t]' -or $relative -eq 'SHA256SUMS') {
            throw "Unsafe manifest path: $relative"
        }
        foreach ($part in $relative.Split('/')) {
            if ($part -eq '' -or $part -eq '.' -or $part -eq '..' -or $part -match '[. ]$') {
                throw "Unsafe manifest path: $relative"
            }
        }
        if (-not $verified.Add($relative)) { throw "Duplicate manifest entry: $relative" }
        $file = Join-Path $packageDir $relative
        Assert-PlainPath $file $false
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Manifest file missing: $relative" }
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) {
            throw "Checksum mismatch: $relative. Download or extract the complete release again."
        }
        $fileCount++
    }
    if ($fileCount -eq 0) { throw 'SHA256SUMS is empty.' }
    foreach ($file in $sourceFiles) {
        $relative = $file.Substring($packageDir.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
        if (-not $verified.Contains($relative)) { throw "Payload file absent from SHA256SUMS: $relative" }
    }
    Write-Host "Verified $fileCount files."

    if (-not [string]::IsNullOrWhiteSpace($Project)) {
        $projectRoot = Get-AbsolutePath $Project
        Assert-PlainPath $projectRoot
        if (-not (Test-Path -LiteralPath $projectRoot -PathType Container)) { throw "Project directory does not exist: $projectRoot" }
        if ([string]::IsNullOrWhiteSpace($CodexDir)) { $CodexDir = Join-Path $projectRoot '.agents/skills' }
        if ([string]::IsNullOrWhiteSpace($ClaudeDir)) { $ClaudeDir = Join-Path $projectRoot '.claude/skills' }
    } else {
        $profileDirectory = [Environment]::GetFolderPath('UserProfile')
        if ([string]::IsNullOrWhiteSpace($profileDirectory)) { throw 'No user profile directory is available; use -Project.' }
        if ([string]::IsNullOrWhiteSpace($CodexDir)) { $CodexDir = Join-Path $profileDirectory '.agents/skills' }
        if ([string]::IsNullOrWhiteSpace($ClaudeDir)) {
            if ([string]::IsNullOrWhiteSpace($env:CLAUDE_CONFIG_DIR)) { $ClaudeDir = Join-Path $profileDirectory '.claude/skills' }
            else { $ClaudeDir = Join-Path $env:CLAUDE_CONFIG_DIR 'skills' }
        }
    }
    $destinations = New-Object 'System.Collections.Generic.List[string]'
    if ($Target -eq 'codex' -or $Target -eq 'both') { $destinations.Add((Get-AbsolutePath $CodexDir)) }
    if ($Target -eq 'claude' -or $Target -eq 'both') {
        $candidate = Get-AbsolutePath $ClaudeDir
        $duplicate = $false
        foreach ($existing in $destinations) { if ($existing -eq $candidate) { $duplicate = $true } }
        if (-not $duplicate) { $destinations.Add($candidate) }
    }

    foreach ($skillsParent in $destinations) {
        if ($skillsParent -eq [System.IO.Path]::GetPathRoot($skillsParent)) {
            throw 'The filesystem root cannot be a skills parent directory.'
        }
        $destination = Join-Path $skillsParent $skillName
        Assert-PlainPath $destination
        if ($destination.StartsWith($packageDir + [System.IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or
            $packageDir.StartsWith($destination + [System.IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or
            $packageDir -eq $destination) {
            throw 'The installation destination must be outside, and must not contain, this release package.'
        }
        if (Test-Path -LiteralPath $destination -PathType Container) { $null = @(Get-RegularTreeFiles $destination) }
        $stagingParent = Split-Path -Parent $skillsParent
        if ([string]::IsNullOrEmpty($stagingParent)) { throw "Invalid skills parent: $skillsParent" }
        Assert-PlainPath (Join-Path $stagingParent "skill-backups/$skillName")
        Write-Host "Destination: $destination"
    }
    if ($destinations.Count -eq 2) {
        $firstDestination = Join-Path $destinations[0] $skillName
        $secondDestination = Join-Path $destinations[1] $skillName
        if ($firstDestination.StartsWith($secondDestination + [System.IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or
            $secondDestination.StartsWith($firstDestination + [System.IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'The two installation destinations must not be nested inside one another.'
        }
    }
    if ($DryRun) {
        Write-Host 'Dry run complete. No installation files or directories were changed.'
        exit 0
    }

    foreach ($skillsParent in $destinations) {
        $destination = Join-Path $skillsParent $skillName
        if (Test-SameTree $payloadDir $destination) {
            Write-Host "Already up to date: $destination"
            continue
        }
        Assert-PlainPath $destination
        $null = New-Item -ItemType Directory -Path $skillsParent -Force
        $stagingParent = Split-Path -Parent $skillsParent
        $suffix = [Guid]::NewGuid().ToString('N')
        $stage = Join-Path $stagingParent ".warren-buffett-stage-$suffix"
        $backup = $null
        $backupMoved = $false
        try {
            $null = New-Item -ItemType Directory -Path $stage
            foreach ($item in @(Get-ChildItem -LiteralPath $payloadDir -Force)) {
                Copy-Item -LiteralPath $item.FullName -Destination $stage -Recurse -Force
            }
            if (Test-Path -LiteralPath $destination -PathType Container) {
                $backupParent = Join-Path $stagingParent "skill-backups/$skillName"
                Assert-PlainPath $backupParent
                $null = New-Item -ItemType Directory -Path $backupParent -Force
                $stamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
                $backup = Join-Path $backupParent "$stamp-$suffix"
                if (Test-Path -LiteralPath $backup) { throw "Backup path already exists: $backup" }
                Move-Item -LiteralPath $destination -Destination $backup
                $backupMoved = $true
                Write-Host "Previous version backed up: $backup"
            }
            Move-Item -LiteralPath $stage -Destination $destination
            $backupMoved = $false
            Write-Host "Installed: $destination"
        } catch {
            if ($backupMoved -and -not (Test-Path -LiteralPath $destination)) {
                try {
                    Move-Item -LiteralPath $backup -Destination $destination
                    Write-Host "Restored previous installation: $destination"
                } catch {
                    Write-Warning "Previous installation remains recoverable at: $backup"
                }
            }
            throw
        } finally {
            if (Test-Path -LiteralPath $stage -PathType Container) {
                Assert-PlainPath $stage
                Remove-Item -LiteralPath $stage -Recurse -Force
            }
        }
    }
    Write-Host ''
    Write-Host 'Ready. Start a new session if the skill does not appear.'
    Write-Host 'Codex: $warren-buffett'
    Write-Host 'Claude Code: /warren-buffett'
    exit 0
} catch {
    Write-Error $_.Exception.Message -ErrorAction Continue
    exit 1
}
