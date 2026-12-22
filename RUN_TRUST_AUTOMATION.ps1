# Local optional scheduler entry point. Dry-run by default. Never embeds credentials.
param(
  [Parameter(Mandatory=$true)][string]$Project,
  [Parameter(Mandatory=$true)][string]$Since,
  [ValidateRange(1,2)][int]$Limit = 2,
  [switch]$Apply,
  [string]$ConfirmProject = ''
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if ($Project -notmatch '^[a-z][a-z0-9-]{4,62}$') { throw 'Explicit valid project required.' }
if ($Since -notmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?Z$') { throw 'Use the existing explicit UTC cutover timestamp.' }
if ($env:FIRESTORE_EMULATOR_HOST) {
  if ($Project -notlike 'demo-*') { throw 'Emulator requires demo project.' }
} elseif ($Project -like 'demo-*') { throw 'Demo project requires emulator.' }
if ($Apply -and $ConfirmProject -cne $Project) { throw 'Apply requires -ConfirmProject matching -Project.' }
# Named mutex prevents overlap on this operator computer; not a distributed lock.
$mutex = New-Object System.Threading.Mutex($false, "WastealthTrust_$Project")
$owned = $false
try {
  try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
  if (!$owned) { Write-Output 'Trust worker already running; skipped.'; exit 0 }
  $argsList = @('functions/refresh_trust_passport.cjs','--project',$Project,'--since',$Since,'--batch','--limit',"$Limit")
  if ($Apply) { $argsList += @('--apply','--confirm-project',$ConfirmProject) }
  & node @argsList
  exit $LASTEXITCODE
} finally {
  if ($owned) { $mutex.ReleaseMutex() }
  $mutex.Dispose()
}
