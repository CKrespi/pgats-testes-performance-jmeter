param(
    [ValidateSet("smoke","closed","open","both")]
    [string]$Model = "both"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$jmx = Join-Path $root "tests\performance-pets.jmx"
$jmeter = "C:\Users\$env:USERNAME\AppData\Local\Programs\JMeter\bin\jmeter.bat"

$javaCandidates = @(
    "C:\Program Files\Microsoft\jdk-21.0.13.102-hotspot",
    "C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot"
)
$javaHome = $javaCandidates | Where-Object { Test-Path "$_\bin\java.exe" } | Select-Object -First 1
if (-not $javaHome) { throw "Java nao encontrado." }
$env:JAVA_HOME = $javaHome
$env:Path = "$javaHome\bin;$env:Path"
if (-not (Test-Path $jmeter)) { throw "JMeter nao encontrado em $jmeter" }

try {
    Invoke-RestMethod -Uri "http://localhost:3000/status" -TimeoutSec 3 | Out-Null
} catch {
    throw "API indisponivel. Execute scripts/start-api.ps1."
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$runDir = Join-Path $root "results\$timestamp-$Model"
New-Item -ItemType Directory -Path $runDir | Out-Null

$closed = $false
$open = $false
switch ($Model) {
    "smoke" { $closed = $true; $open = $false }
    "closed" { $closed = $true; $open = $false }
    "open" { $closed = $false; $open = $true }
    "both" { $closed = $true; $open = $true }
}

$jtl = Join-Path $runDir "result.jtl"
$report = Join-Path $runDir "html-report"
$args = @(
    "-n", "-t", $jmx,
    "-l", $jtl,
    "-e", "-o", $report,
    "-Jclosed_enabled=$($closed.ToString().ToLower())",
    "-Jopen_enabled=$($open.ToString().ToLower())"
)
 $localProperties = Join-Path $root "config\local.properties"
 if (Test-Path $localProperties) {
     Get-Content $localProperties | Where-Object { $_ -match '^[A-Za-z][A-Za-z0-9_.-]*=' } | ForEach-Object {
         $parts = $_ -split '=', 2
         $args += "-J$($parts[0])=$($parts[1])"
     }
 }
if ($Model -eq "smoke") {
    $args += @("-Jclosed_users=1", "-Jclosed_rampup=1", "-Jclosed_iterations=1",
        "-Jopen_enabled=false")
}

Write-Host "Executando $Model..."
& $jmeter @args
if ($LASTEXITCODE -ne 0) { throw "JMeter terminou com codigo $LASTEXITCODE." }
Write-Host "Resultados: $runDir"
