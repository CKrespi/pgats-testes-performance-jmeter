param(
    [string]$ApiUrl = "https://github.com/tiagotaq/api-de-pets.git"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "Verificando pre-requisitos..."
git --version
node --version
npm --version

$javaHome = "C:\Program Files\Microsoft\jdk-21.0.13.102-hotspot"
if (-not (Test-Path "$javaHome\bin\java.exe")) {
    $javaHome = "C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot"
}
if (Test-Path "$javaHome\bin\java.exe") {
    & "$javaHome\bin\java.exe" -version
} else {
    throw "Java nao encontrado. Instale o Microsoft OpenJDK 21 ou Eclipse Temurin 17."
}

if (-not (Test-Path "$root\api-de-pets")) {
    git clone $ApiUrl "$root\api-de-pets"
}

Push-Location "$root\api-de-pets"
if (Test-Path package-lock.json) { npm ci } else { npm install }
Pop-Location

if (-not (Test-Path "$root\config\local.properties")) {
    Copy-Item "$root\config\local.properties.example" "$root\config\local.properties"
}

Write-Host "Configuracao concluida."
