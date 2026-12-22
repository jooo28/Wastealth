$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$pw = Read-Host 'Private backup passphrase (at least 16 characters; do not share)' -AsSecureString
try {
    $env:WASTEALTH_CONFIRM_BACKUP = 'waste2wealth-bc2b1'
    $env:WASTEALTH_BACKUP_PASSWORD = [System.Net.NetworkCredential]::new('', $pw).Password
    node release_tools/cutover_preflight.cjs --snapshot-and-audit
    if ($LASTEXITCODE -ne 0) { throw 'Preflight stopped. Do not deploy rules.' }
} finally {
    Remove-Item Env:WASTEALTH_BACKUP_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:WASTEALTH_CONFIRM_BACKUP -ErrorAction SilentlyContinue
    Remove-Variable pw -ErrorAction SilentlyContinue
}
