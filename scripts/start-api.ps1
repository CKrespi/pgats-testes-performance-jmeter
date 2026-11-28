$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$api = Join-Path $root "api-de-pets"
if (-not (Test-Path $api)) { throw "API nao encontrada. Execute scripts/setup.ps1." }

Push-Location $api
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$api'; npm start"
Pop-Location

for ($i = 0; $i -lt 30; $i++) {
    try {
        $response = Invoke-RestMethod -Uri "http://localhost:3000/status" -TimeoutSec 2
        if ($response.status -eq "Operacional") {
            Write-Host "API disponivel em http://localhost:3000"
            Write-Host "Swagger: http://localhost:3000/api-docs"
            exit 0
        }
    } catch {}
    Start-Sleep -Seconds 1
}
throw "A API nao ficou disponivel em http://localhost:3000."
