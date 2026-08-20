[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Installer = Join-Path $Root 'install.ps1'
$SkillName = 'feynman-rigorous-learning'
$SkillSource = Join-Path $Root "skills/$SkillName"
$PowerShellExecutable = (Get-Process -Id $PID).Path
$IsWindowsPlatform = [Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
if (-not $IsWindowsPlatform -and (Test-Path -LiteralPath '/private/tmp' -PathType Container)) {
    $SystemTemp = '/private/tmp'
}
else {
    $SystemTemp = [System.IO.Path]::GetTempPath()
}
$TempRoot = Join-Path $SystemTemp ("frl-powershell-tests-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $TempRoot | Out-Null
$ReparseDestination = $null
$SourceLink = $null
$TargetLink = $null

function Fail([string]$Message) {
    throw "FAIL: $Message"
}

function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) {
        Fail $Message
    }
}

function Assert-Contains([string]$Path, [string]$Needle) {
    $Text = Get-Content -LiteralPath $Path -Raw
    if (-not $Text.Contains($Needle)) {
        Fail "expected '$Needle' in $Path; got: $Text"
    }
}

function Invoke-ChildScript {
    param(
        [string]$Name,
        [string]$Script,
        [string[]]$Arguments,
        [bool]$ShouldSucceed
    )

    $Output = Join-Path $TempRoot "$Name.out"
    & $PowerShellExecutable -NoLogo -NoProfile -File $Script @Arguments *> $Output
    $Code = $LASTEXITCODE
    if ($ShouldSucceed -and $Code -ne 0) {
        Fail "$Name failed with exit ${Code}: $(Get-Content -LiteralPath $Output -Raw)"
    }
    if (-not $ShouldSucceed -and $Code -eq 0) {
        Fail "$Name unexpectedly succeeded"
    }
    return $Output
}

function Invoke-Installer {
    param(
        [string]$Name,
        [string[]]$Arguments,
        [bool]$ShouldSucceed = $true
    )
    return Invoke-ChildScript -Name $Name -Script $Installer -Arguments $Arguments -ShouldSucceed $ShouldSucceed
}

function Relative-FileMap([string]$Path) {
    $Base = [System.IO.Path]::GetFullPath($Path).TrimEnd([char[]]@('/', '\'))
    $Map = @{}
    foreach ($File in Get-ChildItem -LiteralPath $Base -Recurse -File -Force) {
        $Relative = $File.FullName.Substring($Base.Length).TrimStart([char[]]@('/', '\')).Replace('\', '/')
        $Map[$Relative] = (Get-FileHash -LiteralPath $File.FullName -Algorithm SHA256).Hash
    }
    return $Map
}

function Assert-SkillEqual([string]$Expected, [string]$Actual) {
    $ExpectedMap = Relative-FileMap $Expected
    $ActualMap = Relative-FileMap $Actual
    Assert-True ($ExpectedMap.Count -eq $ActualMap.Count) "file count differs: $Expected vs $Actual"
    foreach ($Key in $ExpectedMap.Keys) {
        Assert-True ($ActualMap.ContainsKey($Key)) "missing installed file: $Key"
        Assert-True ($ActualMap[$Key] -eq $ExpectedMap[$Key]) "installed hash mismatch: $Key"
    }
}

function New-ZipTextEntry([System.IO.Compression.ZipArchive]$Zip, [string]$Name, [string]$Content) {
    $Entry = $Zip.CreateEntry($Name)
    $Writer = [System.IO.StreamWriter]::new($Entry.Open())
    try {
        $Writer.Write($Content)
    }
    finally {
        $Writer.Dispose()
    }
    return $Entry
}

try {
    $Help = Invoke-Installer -Name 'help' -Arguments @('-Help')
    Assert-Contains $Help '-FromLocal'
    Assert-Contains $Help '-DryRun'

    $DryDestination = Join-Path $TempRoot 'dry/skills'
    New-Item -ItemType Directory -Path $DryDestination -Force | Out-Null
    $Dry = Invoke-Installer -Name 'dry' -Arguments @('-FromLocal', $Root, '-Destination', $DryDestination, '-DryRun')
    Assert-Contains $Dry 'Dry run only; no files were changed.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $DryDestination $SkillName))) 'dry-run changed destination'

    $InstallDestination = Join-Path $TempRoot 'local/skills'
    Invoke-Installer -Name 'first' -Arguments @('-FromLocal', $Root, '-Destination', $InstallDestination) | Out-Null
    $InstalledSkill = Join-Path $InstallDestination $SkillName
    Assert-SkillEqual $SkillSource $InstalledSkill

    $Repeat = Invoke-Installer -Name 'repeat' -Arguments @('-FromLocal', $Root, '-Destination', $InstallDestination) -ShouldSucceed $false
    Assert-Contains $Repeat 'already installed'
    Assert-SkillEqual $SkillSource $InstalledSkill

    Set-Content -LiteralPath (Join-Path $InstalledSkill 'legacy-marker') -Value 'legacy' -NoNewline
    $Force = Invoke-Installer -Name 'force' -Arguments @('-FromLocal', $Root, '-Destination', $InstallDestination, '-Force')
    $ForceText = Get-Content -LiteralPath $Force -Raw
    $BackupMatch = [regex]::Match($ForceText, 'Previous installation backup: (.+)')
    Assert-True $BackupMatch.Success 'forced install did not report its backup'
    $Backup = $BackupMatch.Groups[1].Value.Trim()
    Assert-True (Test-Path -LiteralPath (Join-Path $Backup 'legacy-marker') -PathType Leaf) 'forced-install backup is incomplete'
    Assert-SkillEqual $SkillSource $InstalledSkill

    Set-Content -LiteralPath (Join-Path $InstalledSkill 'rollback-marker') -Value 'rollback' -NoNewline
    $RollbackDriver = Join-Path $Root 'tests/fixtures/powershell-failure-driver.ps1'
    $Rollback = Invoke-ChildScript -Name 'rollback' -Script $RollbackDriver -Arguments @(
        '-Mode', 'rollback', '-Installer', $Installer, '-Source', $Root,
        '-Destination', $InstallDestination, '-Target', $InstalledSkill
    ) -ShouldSucceed $false
    Assert-Contains $Rollback 'Restored the previous installation after failure'
    Assert-True (Test-Path -LiteralPath (Join-Path $InstalledSkill 'rollback-marker') -PathType Leaf) 'rollback did not restore the old installation'

    $OwnerDestination = Join-Path $TempRoot 'lock-owner/skills'
    Invoke-Installer -Name 'lock-owner-first' -Arguments @('-FromLocal', $Root, '-Destination', $OwnerDestination) | Out-Null
    $OwnerTarget = Join-Path $OwnerDestination $SkillName
    Set-Content -LiteralPath (Join-Path $OwnerTarget 'owner-marker') -Value 'owner-old' -NoNewline
    $OwnerFailure = Invoke-ChildScript -Name 'lock-owner' -Script $RollbackDriver -Arguments @(
        '-Mode', 'lock-owner', '-Installer', $Installer, '-Source', $Root,
        '-Destination', $OwnerDestination, '-Target', $OwnerTarget
    ) -ShouldSucceed $false
    Assert-Contains $OwnerFailure 'Restored the previous installation after failure'
    Assert-Contains $OwnerFailure 'Installer lock ownership changed; preserving lock'
    Assert-True (Test-Path -LiteralPath (Join-Path $OwnerTarget 'owner-marker') -PathType Leaf) 'lock-owner failure did not restore the old installation'
    Assert-True (Test-Path -LiteralPath (Join-Path $OwnerDestination ".$SkillName.install.lock/owner-intruder") -PathType Leaf) 'foreign lock ownership was not preserved'

    $LockDestination = Join-Path $TempRoot 'lock/skills'
    New-Item -ItemType Directory -Path (Join-Path $LockDestination ".$SkillName.install.lock") -Force | Out-Null
    $Lock = Invoke-Installer -Name 'lock' -Arguments @('-FromLocal', $Root, '-Destination', $LockDestination) -ShouldSucceed $false
    Assert-Contains $Lock 'Another installation is in progress'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $LockDestination $SkillName))) 'lock failure changed target'

    $FileSystemRoot = [System.IO.Path]::GetPathRoot($TempRoot)
    $RootFailure = Invoke-Installer -Name 'root' -Arguments @('-FromLocal', $Root, '-Destination', $FileSystemRoot) -ShouldSucceed $false
    Assert-Contains $RootFailure 'Refusing unsafe destination directory'
    Assert-Contains $RootFailure 'ERROR [destination-resolution]'
    Assert-Contains $RootFailure 'Machine state: no destination files were changed.'

    $RealDestination = Join-Path $TempRoot 'reparse-real'
    New-Item -ItemType Directory -Path $RealDestination | Out-Null
    $ReparseDestination = Join-Path $TempRoot 'reparse-destination'
    try {
        New-Item -ItemType SymbolicLink -Path $ReparseDestination -Target $RealDestination -ErrorAction Stop | Out-Null
    }
    catch {
        New-Item -ItemType Junction -Path $ReparseDestination -Target $RealDestination -ErrorAction Stop | Out-Null
    }
    $Reparse = Invoke-Installer -Name 'reparse-destination' -Arguments @('-FromLocal', $Root, '-Destination', $ReparseDestination) -ShouldSucceed $false
    Assert-Contains $Reparse 'Path itself is a symbolic link or reparse point'

    $SourceLink = Join-Path $TempRoot 'reparse-source'
    try {
        New-Item -ItemType SymbolicLink -Path $SourceLink -Target $SkillSource -ErrorAction Stop | Out-Null
    }
    catch {
        New-Item -ItemType Junction -Path $SourceLink -Target $SkillSource -ErrorAction Stop | Out-Null
    }
    $SourceReparse = Invoke-Installer -Name 'reparse-source' -Arguments @('-FromLocal', $SourceLink, '-Destination', (Join-Path $TempRoot 'source-link-install')) -ShouldSucceed $false
    Assert-Contains $SourceReparse 'Path itself is a symbolic link or reparse point'

    if (-not $IsWindowsPlatform) {
        $MkFifo = Get-Command mkfifo -CommandType Application -ErrorAction Stop | Select-Object -First 1
        $SpecialSource = Join-Path $TempRoot 'special-source'
        Copy-Item -LiteralPath $SkillSource -Destination $SpecialSource -Recurse
        $SpecialLicense = Join-Path $SpecialSource 'LICENSE'
        Remove-Item -LiteralPath $SpecialLicense -Force
        & $MkFifo.Source $SpecialLicense
        if ($LASTEXITCODE -ne 0) {
            Fail 'could not create FIFO fixture'
        }
        $SpecialFailure = Invoke-Installer -Name 'special-source' -Arguments @('-FromLocal', $SpecialSource, '-Destination', (Join-Path $TempRoot 'special-install'), '-DryRun') -ShouldSucceed $false
        Assert-Contains $SpecialFailure 'Source contains a link or special file'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $TempRoot "special-install/$SkillName"))) 'special-file refusal changed target'
    }

    $EqualParent = Join-Path $TempRoot 'equal-source/skills'
    New-Item -ItemType Directory -Path $EqualParent -Force | Out-Null
    $EqualSource = Join-Path $EqualParent $SkillName
    Copy-Item -LiteralPath $SkillSource -Destination $EqualSource -Recurse
    $EqualFailure = Invoke-Installer -Name 'equal-source' -Arguments @('-FromLocal', $EqualSource, '-Destination', $EqualParent, '-Force') -ShouldSucceed $false
    Assert-Contains $EqualFailure 'Destination must not be inside the source skill directory'
    Assert-SkillEqual $SkillSource $EqualSource
    $UnexpectedEqualBackup = Get-ChildItem -LiteralPath $EqualParent -Directory -Filter "$SkillName.backup-*" -ErrorAction SilentlyContinue
    Assert-True ($null -eq $UnexpectedEqualBackup) 'equal source/destination check created a backup'

    $NestedParent = Join-Path $TempRoot 'nested-source/skills'
    $NestedTarget = Join-Path $NestedParent $SkillName
    $NestedSource = Join-Path $NestedTarget 'source-skill'
    New-Item -ItemType Directory -Path $NestedTarget -Force | Out-Null
    Copy-Item -LiteralPath $SkillSource -Destination $NestedSource -Recurse
    Set-Content -LiteralPath (Join-Path $NestedTarget 'preserve-marker') -Value 'preserve-target' -NoNewline
    $NestedFailure = Invoke-Installer -Name 'nested-source' -Arguments @('-FromLocal', $NestedSource, '-Destination', $NestedParent, '-Force') -ShouldSucceed $false
    Assert-Contains $NestedFailure 'Source skill directory must not be inside the destination skill directory'
    Assert-SkillEqual $SkillSource $NestedSource
    Assert-True (Test-Path -LiteralPath (Join-Path $NestedTarget 'preserve-marker') -PathType Leaf) 'nested source/destination check modified the target'
    $UnexpectedNestedBackup = Get-ChildItem -LiteralPath $NestedParent -Directory -Filter "$SkillName.backup-*" -ErrorAction SilentlyContinue
    Assert-True ($null -eq $UnexpectedNestedBackup) 'nested source/destination check created a backup'

    $TargetLinkDestination = Join-Path $TempRoot 'target-link/skills'
    $TargetLinkReal = Join-Path $TempRoot 'target-link-real'
    New-Item -ItemType Directory -Path $TargetLinkDestination -Force | Out-Null
    New-Item -ItemType Directory -Path $TargetLinkReal -Force | Out-Null
    $TargetLink = Join-Path $TargetLinkDestination $SkillName
    try {
        New-Item -ItemType SymbolicLink -Path $TargetLink -Target $TargetLinkReal -ErrorAction Stop | Out-Null
    }
    catch {
        New-Item -ItemType Junction -Path $TargetLink -Target $TargetLinkReal -ErrorAction Stop | Out-Null
    }
    $TargetReparse = Invoke-Installer -Name 'target-reparse' -Arguments @('-FromLocal', $Root, '-Destination', $TargetLinkDestination, '-Force') -ShouldSucceed $false
    Assert-Contains $TargetReparse 'Destination is a symbolic link or reparse point'

    $UserHome = [Environment]::GetFolderPath('UserProfile')
    $UserMappings = @{
        'universal' = '.agents/skills'
        'claude-code' = '.claude/skills'
        'codex' = '.codex/skills'
        'github-copilot' = '.copilot/skills'
        'opencode' = '.config/opencode/skills'
    }
    foreach ($Agent in $UserMappings.Keys) {
        $Map = Invoke-Installer -Name "map-user-$Agent" -Arguments @('-FromLocal', $Root, '-Agent', $Agent, '-Scope', 'user', '-DryRun')
        $Expected = Join-Path (Join-Path $UserHome $UserMappings[$Agent]) $SkillName
        Assert-Contains $Map "Destination: $Expected"
    }

    $Project = Join-Path $TempRoot 'project'
    New-Item -ItemType Directory -Path $Project | Out-Null
    Push-Location $Project
    try {
        foreach ($Agent in @('universal', 'codex', 'github-copilot', 'opencode')) {
            $Map = Invoke-Installer -Name "map-project-$Agent" -Arguments @('-FromLocal', $Root, '-Agent', $Agent, '-Scope', 'project', '-DryRun')
            Assert-Contains $Map "Destination: $(Join-Path $Project ".agents/skills/$SkillName")"
        }
        $ClaudeMap = Invoke-Installer -Name 'map-project-claude' -Arguments @('-FromLocal', $Root, '-Agent', 'claude-code', '-Scope', 'project', '-DryRun')
        Assert-Contains $ClaudeMap "Destination: $(Join-Path $Project ".claude/skills/$SkillName")"
    }
    finally {
        Pop-Location
    }

    $ArchiveParent = Join-Path $TempRoot 'archive-source'
    $ArchiveRepository = Join-Path $ArchiveParent 'repository-commit'
    $ArchiveSkills = Join-Path $ArchiveRepository 'skills'
    New-Item -ItemType Directory -Path $ArchiveSkills -Force | Out-Null
    Copy-Item -LiteralPath $SkillSource -Destination (Join-Path $ArchiveSkills $SkillName) -Recurse
    Set-Content -LiteralPath (Join-Path $ArchiveRepository 'outside.txt') -Value 'must-not-be-extracted' -NoNewline
    $GoodArchive = Join-Path $TempRoot 'good.zip'
    Compress-Archive -LiteralPath $ArchiveRepository -DestinationPath $GoodArchive
    $ArchiveDriver = Join-Path $Root 'tests/fixtures/powershell-archive-driver.ps1'
    $RemoteDestination = Join-Path $TempRoot 'remote/skills'
    Invoke-ChildScript -Name 'remote-archive' -Script $ArchiveDriver -Arguments @(
        '-Installer', $Installer, '-Archive', $GoodArchive, '-Destination', $RemoteDestination
    ) -ShouldSucceed $true | Out-Null
    Assert-SkillEqual $SkillSource (Join-Path $RemoteDestination $SkillName)
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $RemoteDestination "$SkillName/outside.txt"))) 'PowerShell archive extracted a file outside the target skill'

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $TraversalArchive = Join-Path $TempRoot 'traversal.zip'
    Copy-Item -LiteralPath $GoodArchive -Destination $TraversalArchive
    $Zip = [System.IO.Compression.ZipFile]::Open($TraversalArchive, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        New-ZipTextEntry $Zip '../escape.txt' 'unsafe' | Out-Null
    }
    finally {
        $Zip.Dispose()
    }
    $Traversal = Invoke-ChildScript -Name 'traversal-archive' -Script $ArchiveDriver -Arguments @(
        '-Installer', $Installer, '-Archive', $TraversalArchive, '-Destination', (Join-Path $TempRoot 'traversal-install')
    ) -ShouldSucceed $false
    Assert-Contains $Traversal 'Archive contains an unsafe path'

    $LinkArchive = Join-Path $TempRoot 'link.zip'
    Copy-Item -LiteralPath $GoodArchive -Destination $LinkArchive
    $Zip = [System.IO.Compression.ZipFile]::Open($LinkArchive, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $Entry = New-ZipTextEntry $Zip 'repository-commit/unsafe-link' 'target'
        $Entry.ExternalAttributes = [int](0xA1FF -shl 16)
    }
    finally {
        $Zip.Dispose()
    }
    $LinkFailure = Invoke-ChildScript -Name 'link-archive' -Script $ArchiveDriver -Arguments @(
        '-Installer', $Installer, '-Archive', $LinkArchive, '-Destination', (Join-Path $TempRoot 'link-install')
    ) -ShouldSucceed $false
    Assert-Contains $LinkFailure 'Archive contains a link or special-file entry'

    $DuplicateArchive = Join-Path $TempRoot 'duplicate.zip'
    Copy-Item -LiteralPath $GoodArchive -Destination $DuplicateArchive
    $Zip = [System.IO.Compression.ZipFile]::Open($DuplicateArchive, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        New-ZipTextEntry $Zip "repository-commit/skills/$SkillName/skill.md" 'duplicate-case' | Out-Null
    }
    finally {
        $Zip.Dispose()
    }
    $Duplicate = Invoke-ChildScript -Name 'duplicate-archive' -Script $ArchiveDriver -Arguments @(
        '-Installer', $Installer, '-Archive', $DuplicateArchive, '-Destination', (Join-Path $TempRoot 'duplicate-install')
    ) -ShouldSucceed $false
    Assert-Contains $Duplicate 'duplicate target path'

    $RaceDestination = Join-Path $TempRoot 'race/skills'
    Invoke-Installer -Name 'race-first' -Arguments @('-FromLocal', $Root, '-Destination', $RaceDestination) | Out-Null
    $RaceTarget = Join-Path $RaceDestination $SkillName
    Set-Content -LiteralPath (Join-Path $RaceTarget 'original-marker') -Value 'original' -NoNewline
    $Race = Invoke-ChildScript -Name 'race' -Script $RollbackDriver -Arguments @(
        '-Mode', 'race', '-Installer', $Installer, '-Source', $Root,
        '-Destination', $RaceDestination, '-Target', $RaceTarget
    ) -ShouldSucceed $false
    Assert-Contains $Race 'Previous installation remains at'
    Assert-True (Test-Path -LiteralPath (Join-Path $RaceTarget 'race-marker') -PathType Leaf) 'race target was overwritten'
    $RaceText = Get-Content -LiteralPath $Race -Raw
    $RaceBackupMatch = [regex]::Match($RaceText, 'Previous installation remains at: (.+)')
    Assert-True $RaceBackupMatch.Success 'no-clobber race did not report backup location'
    Assert-True (Test-Path -LiteralPath (Join-Path $RaceBackupMatch.Groups[1].Value.Trim() 'original-marker') -PathType Leaf) 'no-clobber backup lost original install'

    $global:LASTEXITCODE = 0
    Write-Output 'PowerShell installer tests: PASS'
}
finally {
    foreach ($LinkPath in @($ReparseDestination, $SourceLink, $TargetLink)) {
        if ($LinkPath -and (Test-Path -LiteralPath $LinkPath)) {
            Remove-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
        }
    }
    if (Test-Path -LiteralPath $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force
    }
}
