$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
foreach ($app in @('blockwell', 'minegrid', 'colorpour', 'snaketrail', 'memora')) {
    Push-Location (Join-Path $repoRoot ('apps\' + $app))
    try {
        Write-Host "Checking $app"
        flutter pub get --enforce-lockfile
        if ($LASTEXITCODE -ne 0) { throw "$app dependency resolution failed" }
        flutter analyze --no-fatal-infos
        if ($LASTEXITCODE -ne 0) { throw "$app analysis failed" }
        flutter test
        if ($LASTEXITCODE -ne 0) { throw "$app tests failed" }
    } finally { Pop-Location }
}
