$ErrorActionPreference = "SilentlyContinue"

$AppDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$StartPort = 4173
$IndexPath = Join-Path $AppDir "index.html"

function Test-PortOpen {
  param([int]$PortNumber)
  try {
    $client = New-Object Net.Sockets.TcpClient
    $async = $client.BeginConnect("127.0.0.1", $PortNumber, $null, $null)
    $ok = $async.AsyncWaitHandle.WaitOne(250)
    if ($ok) { $client.EndConnect($async) }
    $client.Close()
    return $ok
  } catch {
    return $false
  }
}

function Test-AppUrl {
  param([int]$PortNumber)
  try {
    $response = Invoke-WebRequest -Uri "http://127.0.0.1:$PortNumber/index.html" -UseBasicParsing -TimeoutSec 2
    return ($response.Content -like "*Mental Math Mastery*")
  } catch {
    return $false
  }
}

function Find-Python {
  $python = Get-Command python -ErrorAction SilentlyContinue
  if ($python) { return $python.Source }

  $py = Get-Command py -ErrorAction SilentlyContinue
  if ($py) { return $py.Source }

  return $null
}

function Find-Browser {
  $edge = Get-Command msedge.exe -ErrorAction SilentlyContinue
  if ($edge) { return $edge.Source }

  $chrome = Get-Command chrome.exe -ErrorAction SilentlyContinue
  if ($chrome) { return $chrome.Source }

  $edgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
  if (Test-Path $edgePath) { return $edgePath }

  $chromePath = "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe"
  if (Test-Path $chromePath) { return $chromePath }

  return $null
}

function Get-FileUrl {
  param([string]$Path)
  return ([System.Uri]::new((Resolve-Path -LiteralPath $Path).Path)).AbsoluteUri
}

function Open-AppUrl {
  param([string]$Url)
  $browser = Find-Browser
  if ($browser) {
    Start-Process -FilePath $browser -ArgumentList "--app=$Url", "--new-window"
  } else {
    Start-Process $Url
  }
}

function Start-AppServer {
  param([string]$PythonExe, [int]$PortNumber)

  $quotedAppDir = '"' + $AppDir + '"'
  $args = if ((Split-Path -Leaf $PythonExe) -ieq "py.exe") {
    "-3 -m http.server $PortNumber --bind 127.0.0.1 --directory $quotedAppDir"
  } else {
    "-m http.server $PortNumber --bind 127.0.0.1 --directory $quotedAppDir"
  }

  Start-Process -FilePath $PythonExe -ArgumentList $args -WindowStyle Hidden | Out-Null
  for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 150
    if (Test-AppUrl -PortNumber $PortNumber) { return $true }
  }
  return $false
}

function Start-OcrServer {
  param([string]$PythonExe)

  $ocrPath = Join-Path $AppDir "paddle_ocr_server.py"
  if (-not (Test-Path $ocrPath)) { return }
  if (Test-PortOpen -PortNumber 8765) { return }

  $quotedOcrPath = '"' + $ocrPath + '"'
  $args = if ((Split-Path -Leaf $PythonExe) -ieq "py.exe") {
    "-3 $quotedOcrPath"
  } else {
    $quotedOcrPath
  }

  Start-Process -FilePath $PythonExe -ArgumentList $args -WorkingDirectory $AppDir -WindowStyle Hidden | Out-Null
}

function Show-Error {
  param([string]$Message)
  Add-Type -AssemblyName System.Windows.Forms
  [System.Windows.Forms.MessageBox]::Show($Message, "Mental Math Mastery") | Out-Null
}

if (-not (Test-Path $IndexPath)) {
  Show-Error "Không tìm thấy index.html trong thư mục app."
  exit
}

$port = $StartPort
$pythonExe = Find-Python

if (-not $pythonExe) {
  Open-AppUrl -Url (Get-FileUrl -Path $IndexPath)
  exit
}

Start-OcrServer -PythonExe $pythonExe

$started = $false
for ($candidate = $StartPort; $candidate -le ($StartPort + 80); $candidate++) {
  if (-not (Test-PortOpen -PortNumber $candidate)) {
    $port = $candidate
    $started = Start-AppServer -PythonExe $pythonExe -PortNumber $port
    if ($started) { break }
  }
}

if (-not $started) {
  Open-AppUrl -Url (Get-FileUrl -Path $IndexPath)
  exit
}

$url = "http://127.0.0.1:$port/index.html"
Open-AppUrl -Url $url
