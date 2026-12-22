param([Parameter(Mandatory=$true)][string]$Project,[Parameter(Mandatory=$true)][string]$Ref,[Parameter(Mandatory=$true)][string]$Operation,[string[]]$Target=@())
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
& node release_tools/production_engineering.cjs inspect staging $Project $Ref
if ($LASTEXITCODE -ne 0) { throw 'Staging preflight failed.' }
if ($env:WASTEALTH_OPERATOR_WEB_API_KEY -notmatch '^AIza[A-Za-z0-9_-]{30,60}$') { throw 'Set the STAGING public Web API key first.' }
$cred=Get-Credential -Message 'Synthetic staging operator only (email/password). Do not use a live account.'
if (!$cred) { throw 'Cancelled.' }
$payload=@{email=$cred.UserName;password=$cred.GetNetworkCredential().Password}
if ($Operation -eq 'case-review') { $payload.note=Read-Host 'Private review note (10-1000 chars, synthetic only)' }
try {
  $json=$payload | ConvertTo-Json -Compress
  # ASCII JSON escaping keeps Unicode intact through Windows PowerShell stdin.
  $json=[regex]::Replace($json,'[^\x00-\x7F]',{param($m) '\u{0:x4}' -f [int][char]$m.Value})
  $json | & node functions/delegated_operator.cjs $Project $Ref $Operation @Target
  if ($LASTEXITCODE -ne 0) { throw 'Operation not confirmed.' }
} finally { $payload.password=$null; $json=$null; $cred=$null }
