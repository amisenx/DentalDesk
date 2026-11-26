# Build windows\Application-Setup.exe with Inno Setup.
# Requires: Flutter (with Visual Studio C++), Maven, and Inno Setup 6.3 or newer.
# The Flutter Windows runner cannot be compiled on Linux.
$ErrorActionPreference = "Stop"

$Packaging = Split-Path -Parent $MyInvocation.MyCommand.Path
# Script lives in packaging/windows, so the repo root is two levels up.
$Root = Split-Path -Parent (Split-Path -Parent $Packaging)
$Payload = Join-Path $Packaging "payload"
$Cache = Join-Path $Root ".runtime\packaging"
New-Item -ItemType Directory -Force -Path $Cache | Out-Null

Write-Host "== Backend jar =="
Push-Location $Root
& mvn -q -DskipTests package
if ($LASTEXITCODE -ne 0) { throw "mvn package failed" }
Pop-Location
$Jar = Join-Path $Root "target\DentalDesk-0.0.1-SNAPSHOT.jar"

Write-Host "== Flutter Windows release =="
Push-Location (Join-Path $Root "client")
& flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw "flutter build windows failed" }
Pop-Location
$Bundle = Join-Path $Root "client\build\windows\x64\runner\Release"
if (-not (Test-Path (Join-Path $Bundle "dentaldesk.exe"))) {
  throw "dentaldesk.exe was not produced"
}

Write-Host "== Private Java runtime =="
$JreZip = Join-Path $Cache "temurin17-jre-windows-x64.zip"
if (-not (Test-Path $JreZip)) {
  $url = "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jre/hotspot/normal/eclipse?project=jdk"
  Invoke-WebRequest -Uri $url -OutFile $JreZip
}
$JreSrc = Join-Path $Cache "jre-src"
if (Test-Path $JreSrc) { Remove-Item -Recurse -Force $JreSrc }
Expand-Archive -Path $JreZip -DestinationPath $JreSrc
$JreHome = Get-ChildItem $JreSrc -Directory | Select-Object -First 1

Write-Host "== Stage installer payload =="
if (Test-Path $Payload) { Remove-Item -Recurse -Force $Payload }
New-Item -ItemType Directory -Force -Path "$Payload\client", "$Payload\backend", "$Payload\jre" | Out-Null
Copy-Item -Recurse "$Bundle\*" "$Payload\client\"
Copy-Item $Jar "$Payload\backend\dentaldesk.jar"
Copy-Item -Recurse "$($JreHome.FullName)\*" "$Payload\jre\"
Copy-Item (Join-Path $Root "client\windows\runner\resources\app_icon.ico") (Join-Path $Packaging "app_icon.ico")

Write-Host "== Inno Setup =="
$iscc = $null
$cmd = Get-Command iscc.exe -ErrorAction SilentlyContinue
if ($cmd) { $iscc = $cmd.Source }
if (-not $iscc) {
  foreach ($candidate in @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
  )) {
    if (Test-Path $candidate) { $iscc = $candidate; break }
  }
}
if (-not $iscc) {
  throw "Inno Setup 6 (ISCC.exe) was not found. Install it from https://jrsoftware.org/isdl.php"
}
Push-Location $Packaging
& $iscc "dentaldesk.iss"
if ($LASTEXITCODE -ne 0) { throw "ISCC failed" }
Pop-Location

$Out = Join-Path $Root "windows\Application-Setup.exe"
if (-not (Test-Path $Out)) { throw "Application-Setup.exe was not produced" }
Write-Host "Built $Out"
