$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if ($env:WASTEALTH_PRODUCTION_SIGNING) { throw 'Unexpected production signing mode in private test build.' }
if (!(Test-Path wastealth.public.json)) { throw 'Copy wastealth.public.example.json to wastealth.public.json and configure the public values first.' }
$config = Get-Content wastealth.public.json -Raw | ConvertFrom-Json
if ($config.SUPABASE_URL -notmatch '^https://[a-z0-9]+\.supabase\.co/?$' -or !$config.SUPABASE_PUBLISHABLE_KEY -or $config.SUPABASE_PUBLISHABLE_KEY -match 'YOUR_|^sb_secret_') { throw 'Set a valid public Supabase URL and publishable key; never use a secret key.' }
$allowed = @('SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','NOTIFICATION_WORKER_URL')
if (@($config.PSObject.Properties.Name | Where-Object { $_ -notin $allowed }).Count -gt 0) { throw 'Unexpected field in public build config. Do not include secrets.' }
$key = $config.SUPABASE_PUBLISHABLE_KEY
if ($key -notlike 'sb_publishable_*') {
  try {
    $p = $key.Split('.')[1].Replace('-','+').Replace('_','/')
    while ($p.Length % 4 -ne 0) { $p += '=' }
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($p)) | ConvertFrom-Json
    if ($claims.role -ne 'anon') { throw 'not anon' }
  } catch { throw 'Use a Supabase publishable or legacy anon key, not a service_role key.' }
}
flutter pub get --enforce-lockfile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
flutter analyze
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
flutter build apk --release --dart-define-from-file=wastealth.public.json
exit $LASTEXITCODE
