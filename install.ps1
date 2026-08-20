[CmdletBinding()]
param(
    [ValidateSet('universal', 'claude-code', 'codex', 'github-copilot', 'opencode')]
    [string]$Agent = 'universal',

    [ValidateSet('user', 'project')]
    [string]$Scope = 'user',

    [string]$Ref = $(if ($env:FRL_REF) { $env:FRL_REF } else { 'main' }),

    [string]$Destination,

    [string]$FromLocal,

    [switch]$Force,

    [switch]$DryRun,

    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$SkillName = 'feynman-rigorous-learning'
$Repository = '0neblaze/feynman-rigorous-learning'
$TempRoot = $null
$StagingDirectory = $null
$BackupDirectory = $null
$BackupRoot = $null
$LockDirectory = $null
$LockOwned = $false
$LockToken = $null
$TargetDirectory = $null
$FailureLayer = 'argument-validation'
$SkillsDirectoryExistedInitially = $null
$TargetExistedInitially = $null
$RollbackRestored = $false

trap {
    [Console]::Error.WriteLine("ERROR [$FailureLayer]: $($_.Exception.Message)")
    [Console]::Error.WriteLine('Machine state: no destination files were changed.')
    exit 1
}

function Show-Usage {
    @'
Install Feynman Rigorous Learning as an Agent Skill.

Usage:
  ./install.ps1 [options]

Options:
  -Agent NAME          universal, claude-code, codex, github-copilot, or opencode
                       (default: universal)
  -Scope SCOPE         user or project (default: user)
  -Ref REF             Git branch, tag, or commit to download (default: main)
  -Destination DIR     Override the parent skills directory
  -FromLocal DIR       Install from a local skill folder or repository checkout
  -Force               Replace an existing install after creating a backup
  -DryRun              Print the resolved source and destination without writing
  -Help                Show this help

Examples:
  ./install.ps1
  ./install.ps1 -Agent claude-code -Scope user
  ./install.ps1 -Agent codex -Scope project -Ref v1.0.0
  ./install.ps1 -FromLocal . -Destination ./tmp/agent-skills
'@
}

function Fail([string]$Message) {
    throw $Message
}

function Test-SafeArchiveEntry([string]$Name) {
    if ([string]::IsNullOrWhiteSpace($Name)) {
        return $true
    }

    if ([System.IO.Path]::IsPathRooted($Name)) {
        return $false
    }

    if ($Name.Contains(':') -or $Name.Contains('\') -or $Name -match '[\x00-\x1F]') {
        return $false
    }

    $Segments = $Name -split '/'
    return -not ($Segments -contains '..')
}

function Test-SafeArchiveType([object]$Entry) {
    $UnixMode = (($Entry.ExternalAttributes -shr 16) -band 0xFFFF)
    $UnixType = ($UnixMode -band 0xF000)
    $DosReparsePoint = ($Entry.ExternalAttributes -band [int][System.IO.FileAttributes]::ReparsePoint) -ne 0

    if ($DosReparsePoint) {
        return $false
    }

    return $UnixType -eq 0 -or $UnixType -eq 0x4000 -or $UnixType -eq 0x8000
}

function Assert-NoReparseAncestor([string]$Path) {
    $Probe = [System.IO.Path]::GetFullPath($Path)
    while ($true) {
        $Item = Get-Item -LiteralPath $Probe -Force -ErrorAction SilentlyContinue
        if ($null -ne $Item) {
            if ($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                Fail "Path contains a symbolic link or reparse point: $($Item.FullName). No destination files were changed."
            }
        }

        $Parent = [System.IO.Path]::GetDirectoryName($Probe)
        if ([string]::IsNullOrWhiteSpace($Parent) -or $Parent -eq $Probe) {
            break
        }
        $Probe = $Parent
    }
}

function Resolve-SafePath([string]$Path, [bool]$RejectLeafReparse) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        Fail 'Path is empty. No destination files were changed.'
    }

    $FullPath = [System.IO.Path]::GetFullPath($Path)
    $Root = [System.IO.Path]::GetPathRoot($FullPath)
    $Current = $Root
    $Tail = $FullPath.Substring($Root.Length)
    $Segments = @($Tail -split '[\\/]' | Where-Object { $_ -ne '' })
    $IsWindowsPlatform = [Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT

    for ($Index = 0; $Index -lt $Segments.Count; $Index++) {
        $Candidate = Join-Path $Current $Segments[$Index]
        $Item = Get-Item -LiteralPath $Candidate -Force -ErrorAction SilentlyContinue
        if ($null -eq $Item) {
            $Current = $Candidate
            continue
        }

        if ($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            $IsLeaf = $Index -eq ($Segments.Count - 1)
            if ($RejectLeafReparse -and $IsLeaf) {
                Fail "Path itself is a symbolic link or reparse point: $($Item.FullName). No destination files were changed."
            }
            if ($IsWindowsPlatform) {
                Fail "Path contains a symbolic link or reparse point: $($Item.FullName). No destination files were changed."
            }
            $ResolvedTarget = $Item.ResolveLinkTarget($true)
            if ($null -eq $ResolvedTarget) {
                Fail "Path contains an unresolved symbolic link: $($Item.FullName). No destination files were changed."
            }
            $Current = $ResolvedTarget.FullName
        }
        else {
            $Current = $Item.FullName
        }
    }

    return [System.IO.Path]::GetFullPath($Current)
}

function Test-PathWithin([string]$Parent, [string]$Candidate) {
    $Separator = [System.IO.Path]::DirectorySeparatorChar
    $ParentPath = [System.IO.Path]::GetFullPath($Parent).TrimEnd([char[]]@('/', '\'))
    $ParentPrefix = $ParentPath + $Separator
    $CandidatePath = [System.IO.Path]::GetFullPath($Candidate).TrimEnd([char[]]@('/', '\'))
    $Comparison = if ($Separator -eq '\') {
        [System.StringComparison]::OrdinalIgnoreCase
    }
    else {
        [System.StringComparison]::Ordinal
    }
    if ($CandidatePath.Equals($ParentPath, $Comparison)) {
        return $true
    }
    return $CandidatePath.StartsWith($ParentPrefix, $Comparison)
}

function Resolve-LocalSkill([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        Fail '--from-local requires a non-empty path. No destination files were changed.'
    }
    $Resolved = Resolve-SafePath $Path $true
    if (-not (Test-Path -LiteralPath $Resolved -PathType Container)) {
        Fail "Local source directory does not exist: $Path. No destination files were changed."
    }
    if (Test-Path -LiteralPath (Join-Path $Resolved 'SKILL.md') -PathType Leaf) {
        return $Resolved
    }

    $Nested = Join-Path $Resolved "skills/$SkillName"
    if (Test-Path -LiteralPath (Join-Path $Nested 'SKILL.md') -PathType Leaf) {
        return $Nested
    }

    Fail "Local source does not contain $SkillName/SKILL.md: $Path. No destination files were changed."
}

function Assert-RegularSourceFile([System.IO.FileInfo]$File) {
    $IsWindowsPlatform = [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform(
        [System.Runtime.InteropServices.OSPlatform]::Windows
    )
    if ($IsWindowsPlatform) {
        return
    }

    $StatCommand = Get-Command stat -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($null -eq $StatCommand) {
        Fail 'Required command not found: stat. No destination files were changed.'
    }

    $RunningOnMacOS = [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform(
        [System.Runtime.InteropServices.OSPlatform]::OSX
    )
    $RunningOnLinux = [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform(
        [System.Runtime.InteropServices.OSPlatform]::Linux
    )
    if (-not $RunningOnMacOS -and -not $RunningOnLinux) {
        Fail 'Unsupported Unix platform for source file-type validation. No destination files were changed.'
    }

    $PreviousLocale = $env:LC_ALL
    try {
        $env:LC_ALL = 'C'
        if ($RunningOnMacOS) {
            $TypeOutput = (& $StatCommand.Source '-f' '%HT' '--' $File.FullName 2>$null | Out-String).Trim()
            $ExpectedType = 'Regular File'
        }
        else {
            $TypeOutput = (& $StatCommand.Source '-c' '%F' '--' $File.FullName 2>$null | Out-String).Trim()
            $ExpectedType = 'regular file'
        }
        if ($LASTEXITCODE -ne 0) {
            Fail "Could not determine source file type: $($File.FullName). No destination files were changed."
        }
    }
    finally {
        $env:LC_ALL = $PreviousLocale
    }

    if ($TypeOutput -cne $ExpectedType) {
        Fail "Source contains a link or special file: $($File.FullName). No destination files were changed."
    }
}

function Assert-SkillSource([string]$Path) {
    $RootItem = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($RootItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        Fail "Source is a symbolic link or reparse point: $Path. No destination files were changed."
    }

    $RequiredFiles = @(
        'SKILL.md',
        'LICENSE',
        'agents/openai.yaml',
        'prompts/01-intuition-builder.md',
        'prompts/02-feynman-interrogator.md',
        'prompts/03-formal-reconstruction.md',
        'prompts/04-mastery-transfer-examiner.md',
        'references/lesson-deep-dive-mode.md',
        'references/exercise-deep-analysis-mode.md',
        'references/mind-map-and-synthesis.md',
        'examples/usage-examples.md'
    )
    foreach ($RequiredFile in $RequiredFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $Path $RequiredFile) -PathType Leaf)) {
            Fail "Skill source is incomplete; missing $RequiredFile. No destination files were changed."
        }
    }

    $SourceBase = [System.IO.Path]::GetFullPath($Path).TrimEnd([char[]]@('/', '\'))
    $ActualFiles = @(Get-ChildItem -LiteralPath $Path -Recurse -File -Force)
    if ($ActualFiles.Count -ne $RequiredFiles.Count) {
        Fail "Skill source has an unexpected file inventory; expected $($RequiredFiles.Count) regular files, found $($ActualFiles.Count). No destination files were changed."
    }
    $ActualRelative = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($ActualFile in $ActualFiles) {
        Assert-RegularSourceFile $ActualFile
        $Relative = $ActualFile.FullName.Substring($SourceBase.Length).TrimStart([char[]]@('/', '\')).Replace('\', '/')
        if (-not $ActualRelative.Add($Relative)) {
            Fail "Skill source contains a duplicate file path: $Relative. No destination files were changed."
        }
    }
    foreach ($RequiredFile in $RequiredFiles) {
        if (-not $ActualRelative.Contains($RequiredFile)) {
            Fail "Skill source file name or case mismatch: $RequiredFile. No destination files were changed."
        }
    }

    $SkillFile = Join-Path $Path 'SKILL.md'
    $NameMatch = Select-String -LiteralPath $SkillFile -Pattern '^name:\s*feynman-rigorous-learning\s*$' -Quiet
    if (-not $NameMatch) {
        Fail 'Source SKILL.md has an unexpected name. No destination files were changed.'
    }
    $AuthorMatch = Select-String -LiteralPath $SkillFile -Pattern '^\s*author:\s*"?0neblaze"?\s*$' -Quiet
    if (-not $AuthorMatch) {
        Fail 'Source SKILL.md has an unexpected author. No destination files were changed.'
    }
    $VersionMatch = Select-String -LiteralPath $SkillFile -Pattern '^\s*version:\s*"?[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?"?\s*$' -Quiet
    if (-not $VersionMatch) {
        Fail 'Source SKILL.md is missing a valid semantic version. No destination files were changed.'
    }

    $ReparsePoint = Get-ChildItem -LiteralPath $Path -Recurse -Force |
        Where-Object { $_.Attributes -band [System.IO.FileAttributes]::ReparsePoint } |
        Select-Object -First 1
    if ($null -ne $ReparsePoint) {
        Fail "Source contains a symbolic link or reparse point: $($ReparsePoint.FullName). No destination files were changed."
    }
}

function Get-SkillVersion([string]$Path) {
    $Match = Select-String -LiteralPath (Join-Path $Path 'SKILL.md') -Pattern '^\s*version:\s*"?([^"\s]+)"?\s*$' |
        Select-Object -First 1
    if ($null -eq $Match) {
        Fail 'Installed SKILL.md is missing a version.'
    }
    return $Match.Matches[0].Groups[1].Value
}

function Expand-TargetSkill([string]$ArchivePath, [string]$DestinationPath) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        $Candidates = [System.Collections.Generic.List[object]]::new()
        foreach ($Entry in $Zip.Entries) {
            if (-not (Test-SafeArchiveEntry $Entry.FullName)) {
                Fail 'Archive contains an unsafe path. No destination files were changed.'
            }
            if (-not (Test-SafeArchiveType $Entry)) {
                Fail 'Archive contains a link or special-file entry. No destination files were changed.'
            }
            if ($Entry.FullName -cmatch "^[A-Za-z0-9._-]+/skills/$SkillName/SKILL\.md$") {
                $Candidates.Add($Entry)
            }
        }

        if ($Candidates.Count -ne 1) {
            Fail "Expected exactly one $SkillName skill in the archive; found $($Candidates.Count). No destination files were changed."
        }

        $Prefix = $Candidates[0].FullName.Substring(0, $Candidates[0].FullName.Length - 'SKILL.md'.Length)
        New-Item -ItemType Directory -Path $DestinationPath -ErrorAction Stop | Out-Null
        $Seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

        foreach ($Entry in $Zip.Entries) {
            if (-not $Entry.FullName.StartsWith($Prefix, [System.StringComparison]::Ordinal)) {
                continue
            }
            $Relative = $Entry.FullName.Substring($Prefix.Length)
            if ([string]::IsNullOrEmpty($Relative)) {
                continue
            }
            if (-not $Seen.Add($Relative)) {
                Fail "Archive contains a duplicate target path: $Relative. No destination files were changed."
            }

            $RelativePlatform = $Relative.Replace('/', [System.IO.Path]::DirectorySeparatorChar)
            $OutputPath = [System.IO.Path]::GetFullPath((Join-Path $DestinationPath $RelativePlatform))
            if (-not (Test-PathWithin $DestinationPath $OutputPath)) {
                Fail 'Archive target escaped the extraction directory. No destination files were changed.'
            }

            $IsDirectory = $Entry.FullName.EndsWith('/', [System.StringComparison]::Ordinal)
            if ($IsDirectory) {
                [System.IO.Directory]::CreateDirectory($OutputPath) | Out-Null
                continue
            }

            $Parent = [System.IO.Path]::GetDirectoryName($OutputPath)
            [System.IO.Directory]::CreateDirectory($Parent) | Out-Null
            $InputStream = $Entry.Open()
            try {
                $OutputStream = [System.IO.File]::Open($OutputPath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
                try {
                    $InputStream.CopyTo($OutputStream)
                }
                finally {
                    $OutputStream.Dispose()
                }
            }
            finally {
                $InputStream.Dispose()
            }
        }
    }
    finally {
        $Zip.Dispose()
    }
}

if ($Help) {
    Show-Usage
    exit 0
}

$FailureLayer = 'argument-validation'
if ([string]::IsNullOrWhiteSpace($Ref) -or $Ref.StartsWith('-') -or $Ref -notmatch '^[A-Za-z0-9._/-]+$') {
    Fail "Invalid ref: $Ref"
}

$FailureLayer = 'destination-resolution'
if ($Destination) {
    $SkillsDirectory = [System.IO.Path]::GetFullPath($Destination)
}
elseif ($Scope -eq 'project') {
    if ($Agent -eq 'claude-code') {
        $SkillsDirectory = Join-Path (Get-Location).Path '.claude/skills'
    }
    else {
        $SkillsDirectory = Join-Path (Get-Location).Path '.agents/skills'
    }
}
else {
    $HomeDirectory = [Environment]::GetFolderPath('UserProfile')
    if ([string]::IsNullOrWhiteSpace($HomeDirectory)) {
        Fail 'The user home directory could not be resolved. Use -Destination to provide an installation directory.'
    }

    switch ($Agent) {
        'claude-code' { $SkillsDirectory = Join-Path $HomeDirectory '.claude/skills' }
        'codex' { $SkillsDirectory = Join-Path $HomeDirectory '.codex/skills' }
        'github-copilot' { $SkillsDirectory = Join-Path $HomeDirectory '.copilot/skills' }
        'opencode' { $SkillsDirectory = Join-Path $HomeDirectory '.config/opencode/skills' }
        'universal' { $SkillsDirectory = Join-Path $HomeDirectory '.agents/skills' }
    }
}

$SkillsDirectory = Resolve-SafePath $SkillsDirectory $true
$FileSystemRoot = [System.IO.Path]::GetPathRoot($SkillsDirectory)
if ([string]::IsNullOrWhiteSpace($SkillsDirectory) -or $SkillsDirectory -eq $FileSystemRoot) {
    Fail "Refusing unsafe destination directory: $SkillsDirectory"
}
Assert-NoReparseAncestor $SkillsDirectory

$TargetDirectory = Join-Path $SkillsDirectory $SkillName
$SkillsDirectoryExistedInitially = Microsoft.PowerShell.Management\Test-Path -LiteralPath $SkillsDirectory
$TargetExistedInitially = Microsoft.PowerShell.Management\Test-Path -LiteralPath $TargetDirectory
$SourceDescription = if ($FromLocal) { "local:$FromLocal" } else { "https://github.com/$Repository@$Ref" }

if ($DryRun) {
    $FailureLayer = 'dry-run-validation'
    if ($FromLocal) {
        $DrySourceDirectory = Resolve-LocalSkill $FromLocal
        Assert-SkillSource $DrySourceDirectory
    }
    else {
        if (-not (Get-Command Invoke-WebRequest -ErrorAction SilentlyContinue)) {
            Fail 'Required command not found: Invoke-WebRequest. No destination files were changed.'
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
    }

    Write-Output 'Dry run only; no files were changed.'
    Write-Output "Source: $SourceDescription"
    Write-Output "Agent: $Agent"
    Write-Output "Scope: $Scope"
    Write-Output "Destination: $TargetDirectory"
    Write-Output "Existing destination: $(if (Test-Path -LiteralPath $TargetDirectory) { 'yes' } else { 'no' })"
    exit 0
}

try {
    if ($FromLocal) {
        $FailureLayer = 'source-resolution'
        $SourceDirectory = Resolve-LocalSkill $FromLocal
    }
    else {
        $FailureLayer = 'download'
        $TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("feynman-rigorous-learning-" + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
        $Archive = Join-Path $TempRoot 'source.zip'
        $Extracted = Join-Path $TempRoot 'target-skill'

        $Url = "https://codeload.github.com/$Repository/zip/$Ref"
        Write-Output "Downloading $Url"
        Invoke-WebRequest -Uri $Url -OutFile $Archive -UseBasicParsing

        $FailureLayer = 'archive-validation'
        Expand-TargetSkill $Archive $Extracted
        $SourceDirectory = $Extracted
    }

    $FailureLayer = 'source-validation'
    Assert-SkillSource $SourceDirectory

    $FailureLayer = 'destination-safety'
    if (Test-PathWithin $SourceDirectory $TargetDirectory) {
        Fail "Destination must not be inside the source skill directory: $TargetDirectory"
    }
    if (Test-PathWithin $TargetDirectory $SourceDirectory) {
        Fail "Source skill directory must not be inside the destination skill directory: $SourceDirectory"
    }

    $FailureLayer = 'destination-preparation'
    New-Item -ItemType Directory -Path $SkillsDirectory -Force | Out-Null
    Assert-NoReparseAncestor $SkillsDirectory
    $LockDirectory = Join-Path $SkillsDirectory ".$SkillName.install.lock"
    $FailureLayer = 'lock-acquisition'
    try {
        New-Item -ItemType Directory -Path $LockDirectory -ErrorAction Stop | Out-Null
    }
    catch {
        Fail "Another installation is in progress or a stale lock exists: $LockDirectory. Confirm no installer is running before removing a stale lock."
    }
    $LockToken = Join-Path $LockDirectory ("owner-$PID-" + [guid]::NewGuid().ToString('N'))
    try {
        New-Item -ItemType File -Path $LockToken -ErrorAction Stop | Out-Null
        $LockOwned = $true
    }
    catch {
        Remove-Item -LiteralPath $LockDirectory -Force -ErrorAction SilentlyContinue
        $LockDirectory = $null
        $LockToken = $null
        Fail 'Could not create installer lock ownership marker.'
    }

    if (Test-Path -LiteralPath $TargetDirectory) {
        $FailureLayer = 'replacement-policy'
        $TargetItem = Get-Item -LiteralPath $TargetDirectory -Force
        if ($TargetItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            Fail "Destination is a symbolic link or reparse point; refusing to replace it: $TargetDirectory"
        }

        if (-not $Force) {
            Fail "Skill is already installed at $TargetDirectory. Re-run with -Force to replace it. No files were changed."
        }
    }

    $FailureLayer = 'staging'
    $StagingDirectory = Join-Path $SkillsDirectory (".$SkillName.install." + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $StagingDirectory | Out-Null

    Get-ChildItem -LiteralPath $SourceDirectory -Force |
        Copy-Item -Destination $StagingDirectory -Recurse -Force
    Assert-SkillSource $StagingDirectory

    if (Test-Path -LiteralPath $TargetDirectory) {
        $FailureLayer = 'backup'
        $Timestamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
        $BackupRoot = "$TargetDirectory.backup-$Timestamp-$([guid]::NewGuid().ToString('N'))"
        New-Item -ItemType Directory -Path $BackupRoot | Out-Null
        $BackupDirectory = Join-Path $BackupRoot 'previous'
        Move-Item -LiteralPath $TargetDirectory -Destination $BackupDirectory
    }

    $FailureLayer = 'commit'
    if (Test-Path -LiteralPath $TargetDirectory) {
        if ($BackupDirectory) {
            Fail "Destination changed during installation; refusing to overwrite it. Previous installation remains at: $BackupDirectory"
        }
        Fail "Destination appeared during installation; refusing to overwrite it: $TargetDirectory"
    }

    $StagingName = [System.IO.Path]::GetFileName($StagingDirectory)
    [System.IO.Directory]::Move($StagingDirectory, $TargetDirectory)
    $NestedStaging = Join-Path $TargetDirectory $StagingName
    if (Test-Path -LiteralPath $NestedStaging) {
        $StagingDirectory = $NestedStaging
        Fail "Destination changed during the final move; installation was not completed: $TargetDirectory"
    }
    $StagingDirectory = $TargetDirectory
    $FailureLayer = 'post-install-validation'
    Assert-SkillSource $TargetDirectory
    $InstalledVersion = Get-SkillVersion $TargetDirectory
    $StagingDirectory = $null

    Write-Output "Installed $SkillName"
    Write-Output "Version: $InstalledVersion"
    Write-Output "Destination: $TargetDirectory"
    Write-Output "Source: $SourceDescription"
    if ($BackupDirectory) {
        Write-Output "Previous installation backup: $BackupDirectory"
    }
}
catch {
    $FailureMessage = $_.Exception.Message
    if ($StagingDirectory -and (Test-Path -LiteralPath $StagingDirectory)) {
        try {
            Remove-Item -LiteralPath $StagingDirectory -Recurse -Force
            $StagingDirectory = $null
        }
        catch {
            [Console]::Error.WriteLine("ERROR: Could not remove failed staging directory: $StagingDirectory")
        }
    }
    if ($BackupDirectory -and (Test-Path -LiteralPath $BackupDirectory) -and -not (Test-Path -LiteralPath $TargetDirectory)) {
        try {
            Move-Item -LiteralPath $BackupDirectory -Destination $TargetDirectory
            $BackupDirectory = $null
            $RollbackRestored = $true
            if ($BackupRoot -and (Test-Path -LiteralPath $BackupRoot)) {
                Remove-Item -LiteralPath $BackupRoot -Force
                $BackupRoot = $null
            }
            Write-Warning "Restored the previous installation after failure: $TargetDirectory"
        }
        catch {
            [Console]::Error.WriteLine("ERROR: Automatic rollback failed. Previous installation remains at: $BackupDirectory")
        }
    }
    elseif ($BackupDirectory -and (Test-Path -LiteralPath $BackupDirectory)) {
        [Console]::Error.WriteLine("ERROR: Previous installation remains at: $BackupDirectory")
    }
    [Console]::Error.WriteLine("ERROR [$FailureLayer]: $FailureMessage")
    if ($RollbackRestored) {
        [Console]::Error.WriteLine('Machine state: the previous target installation was restored; installer staging was cleaned.')
    }
    elseif ($BackupDirectory -and (Microsoft.PowerShell.Management\Test-Path -LiteralPath $BackupDirectory)) {
        [Console]::Error.WriteLine("Machine state: the previous installation is retained at $BackupDirectory; inspect the reported target before recovery.")
    }
    elseif ($TargetExistedInitially) {
        [Console]::Error.WriteLine("Machine state: the pre-existing target remains at $TargetDirectory; no replacement was committed.")
    }
    elseif ($TargetDirectory -and (Microsoft.PowerShell.Management\Test-Path -LiteralPath $TargetDirectory)) {
        [Console]::Error.WriteLine("Machine state: a target now exists at $TargetDirectory; it was not present at the initial check and was not overwritten.")
    }
    elseif ($SkillsDirectoryExistedInitially -eq $false -and $SkillsDirectory -and (Microsoft.PowerShell.Management\Test-Path -LiteralPath $SkillsDirectory -PathType Container)) {
        [Console]::Error.WriteLine('Machine state: the skills parent directory now exists, but no target Skill was installed; installer staging was cleaned.')
    }
    else {
        [Console]::Error.WriteLine('Machine state: no target Skill files were changed; installer temporary state was cleaned.')
    }
    exit 1
}
finally {
    if ($StagingDirectory -and (Test-Path -LiteralPath $StagingDirectory)) {
        try {
            Remove-Item -LiteralPath $StagingDirectory -Recurse -Force
        }
        catch {
            Write-Warning "Could not remove staging directory: $StagingDirectory"
        }
    }
    if ($TempRoot -and (Test-Path -LiteralPath $TempRoot)) {
        try {
            Remove-Item -LiteralPath $TempRoot -Recurse -Force
        }
        catch {
            Write-Warning "Could not remove temporary directory: $TempRoot"
        }
    }
    if ($BackupRoot -and (Test-Path -LiteralPath $BackupRoot) -and -not (Test-Path -LiteralPath $BackupDirectory)) {
        try {
            Remove-Item -LiteralPath $BackupRoot -Force
            $BackupRoot = $null
        }
        catch {
            Write-Warning "Could not remove empty backup directory: $BackupRoot"
        }
    }
    if ($LockOwned -and $LockToken -and (Test-Path -LiteralPath $LockToken)) {
        try {
            Remove-Item -LiteralPath $LockToken -Force
            Remove-Item -LiteralPath $LockDirectory -Force
            $LockDirectory = $null
            $LockToken = $null
        }
        catch {
            Write-Warning "Could not remove installer lock: $LockDirectory"
        }
    }
    elseif ($LockOwned) {
        Write-Warning "Installer lock ownership changed; preserving lock: $LockDirectory"
    }
}
