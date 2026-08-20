param(
    [Parameter(Mandatory = $true)][string]$Installer,
    [Parameter(Mandatory = $true)][string]$Archive,
    [Parameter(Mandatory = $true)][string]$Destination,
    [string]$Ref = 'v1.0.0'
)

$env:FRL_TEST_ARCHIVE = $Archive

function global:Invoke-WebRequest {
    param(
        [string]$Uri,
        [string]$OutFile,
        [switch]$UseBasicParsing
    )

    Copy-Item -LiteralPath $env:FRL_TEST_ARCHIVE -Destination $OutFile -ErrorAction Stop
}

& $Installer -Destination $Destination -Ref $Ref
if ($?) {
    exit 0
}
exit 1
