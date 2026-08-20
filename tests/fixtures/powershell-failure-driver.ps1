param(
    [Parameter(Mandatory = $true)][ValidateSet('rollback', 'race', 'lock-owner')][string]$Mode,
    [Parameter(Mandatory = $true)][string]$Installer,
    [Parameter(Mandatory = $true)][string]$Source,
    [Parameter(Mandatory = $true)][string]$Destination,
    [Parameter(Mandatory = $true)][string]$Target
)

$global:FRLFailureTriggered = $false
$global:FRLFailureSkillName = 'feynman-rigorous-learning'
$global:FRLFailureMode = $Mode
$global:FRLFailureTarget = [System.IO.Path]::GetFullPath($Target)

function global:Test-Path {
    param(
        [string]$LiteralPath,
        [Microsoft.PowerShell.Commands.TestPathType]$PathType = [Microsoft.PowerShell.Commands.TestPathType]::Any
    )

    $Result = Microsoft.PowerShell.Management\Test-Path -LiteralPath $LiteralPath -PathType $PathType
    $Candidate = if ($LiteralPath) { [System.IO.Path]::GetFullPath($LiteralPath) } else { '' }

    if ($env:FRL_TEST_DEBUG_LOG) {
        Add-Content -LiteralPath $env:FRL_TEST_DEBUG_LOG -Value "candidate=$Candidate target=$global:FRLFailureTarget result=$Result triggered=$global:FRLFailureTriggered"
    }

    if (-not $global:FRLFailureTriggered -and $Candidate -eq $global:FRLFailureTarget -and -not $Result) {
        $Parent = [System.IO.Path]::GetDirectoryName($global:FRLFailureTarget)
        $Leaf = [System.IO.Path]::GetFileName($global:FRLFailureTarget)
        $Backup = Get-ChildItem -LiteralPath $Parent -Directory -Filter "$Leaf.backup-*" -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($env:FRL_TEST_DEBUG_LOG) {
            Add-Content -LiteralPath $env:FRL_TEST_DEBUG_LOG -Value "backup=$($Backup.FullName)"
        }
        if ($null -ne $Backup) {
            $Staging = Get-ChildItem -LiteralPath $Parent -Directory -Force -Filter ".$($global:FRLFailureSkillName).install.*" -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($env:FRL_TEST_DEBUG_LOG) {
                Add-Content -LiteralPath $env:FRL_TEST_DEBUG_LOG -Value "staging=$(if ($Staging) { $Staging.FullName } else { '<none>' })"
            }
            if ($null -ne $Staging) {
                if ($global:FRLFailureMode -in @('rollback', 'lock-owner')) {
                    Remove-Item -LiteralPath $Staging.FullName -Recurse -Force
                    if ($global:FRLFailureMode -eq 'lock-owner') {
                        $LockDirectory = Join-Path $Parent ".$($global:FRLFailureSkillName).install.lock"
                        $OwnerToken = Get-ChildItem -LiteralPath $LockDirectory -File -Filter 'owner-*' -ErrorAction Stop |
                            Select-Object -First 1
                        if ($null -eq $OwnerToken) {
                            throw 'lock-owner fixture could not find installer ownership token'
                        }
                        Remove-Item -LiteralPath $OwnerToken.FullName -Force
                        New-Item -ItemType File -Path (Join-Path $LockDirectory 'owner-intruder') -ErrorAction Stop | Out-Null
                    }
                }
                else {
                    New-Item -ItemType Directory -Path $global:FRLFailureTarget -ErrorAction Stop | Out-Null
                    Set-Content -LiteralPath (Join-Path $global:FRLFailureTarget 'race-marker') -Value 'attacker-owned' -NoNewline
                }
                $global:FRLFailureTriggered = $true
            }
        }
    }

    return $Result
}

& $Installer -FromLocal $Source -Destination $Destination -Force
if ($?) {
    exit 0
}
exit 1
