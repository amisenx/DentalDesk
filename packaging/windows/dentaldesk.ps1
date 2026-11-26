# Starts the bundled DentalDesk server, then the desktop window.
# Clinic data is stored in %LOCALAPPDATA%\DentalDesk.
$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Data = Join-Path $env:LOCALAPPDATA "DentalDesk"
$Db = (Join-Path $Data "dentaldesk.db") -replace '\\', '/'
$Uploads = (Join-Path $Data "uploads\attachments") -replace '\\', '/'
$LogDir = Join-Path $Data "logs"
New-Item -ItemType Directory -Force -Path $Uploads, $LogDir | Out-Null

$Port = 8082
$started = $false
$proc = $null

function Test-Port {
  try {
    $client = New-Object System.Net.Sockets.TcpClient
    $client.Connect("127.0.0.1", $Port)
    $client.Close()
    return $true
  } catch {
    return $false
  }
}

if (-not (Test-Port)) {
  $java = Join-Path $Root "jre\bin\javaw.exe"
  $jar = Join-Path $Root "backend\dentaldesk.jar"
  $log = Join-Path $LogDir "backend.log"
  # One argument string so paths that contain spaces (Program Files, user names)
  # stay intact. Standard output and error cannot share one redirected file.
  $javaArgs = "-jar `"$jar`" --server.port=$Port --spring.datasource.url=`"jdbc:sqlite:$Db`" --dentaldesk.storage.attachment-dir=`"$Uploads`""
  $proc = Start-Process -FilePath $java -WorkingDirectory $Data -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $LogDir "backend.out.log") `
    -RedirectStandardError $log `
    -ArgumentList $javaArgs
  $started = $true
  $ready = $false
  for ($i = 0; $i -lt 90; $i++) {
    if (Test-Port) { $ready = $true; break }
    Start-Sleep -Milliseconds 500
  }
  if (-not $ready) {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force }
    throw "DentalDesk server did not start. See $log and $LogDir\backend.out.log"
  }
}

try {
  $client = Join-Path $Root "client\dentaldesk.exe"
  $window = Start-Process -FilePath $client -Wait -PassThru
  exit $window.ExitCode
} finally {
  if ($started -and $proc -and -not $proc.HasExited) {
    Stop-Process -Id $proc.Id -Force
  }
}
