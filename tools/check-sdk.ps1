# Reports what's installed for Connect IQ development: Java, the active SDK,
# and which simulator devices are downloaded. Usage:
#   powershell -ExecutionPolicy Bypass -File tools\check-sdk.ps1 [deviceId]
# deviceId defaults to fenix6pro.
param([string]$Device = "fenix6pro")

$ciq = Join-Path $env:APPDATA "Garmin\ConnectIQ"

function Show($ok, $label, $detail) {
    $mark = if ($ok) { "[ok]  " } else { "[--]  " }
    Write-Output ("{0}{1,-14} {2}" -f $mark, $label, $detail)
}

# Java: the compiler and simulator tooling need it.
$java = Get-Command java -ErrorAction SilentlyContinue
if ($java) {
    $ver = (& java -version 2>&1 | Select-Object -First 1).ToString()
    Show $true "Java" $ver
} else {
    Show $false "Java" "not on PATH. Install a JDK 17+ (e.g. winget install EclipseAdoptium.Temurin.17.JDK)"
}

# SDK Manager: writes the path of the active SDK to current-sdk.cfg.
$cfg = Join-Path $ciq "current-sdk.cfg"
$sdk = $null
if (Test-Path $cfg) {
    $sdk = (Get-Content $cfg -Raw).Trim()
    Show (Test-Path $sdk) "Active SDK" $sdk
} else {
    Show $false "Active SDK" "none. Install the SDK Manager from developer.garmin.com/connect-iq/sdk"
}

$sdks = Join-Path $ciq "Sdks"
if (Test-Path $sdks) {
    Get-ChildItem $sdks -Directory | ForEach-Object { Write-Output ("      installed    {0}" -f $_.Name) }
}

if ($sdk) {
    $sim = Join-Path $sdk "bin\simulator.exe"
    Show (Test-Path $sim) "Simulator" $sim
}

# Devices: one folder per downloaded device, named by product id.
$devices = Join-Path $ciq "Devices"
if (Test-Path $devices) {
    $ids = Get-ChildItem $devices -Directory | ForEach-Object { $_.Name } | Sort-Object
    Show ($ids -contains $Device) "Device" ("{0} {1}" -f $Device, $(if ($ids -contains $Device) { "downloaded" } else { "missing. SDK Manager > Devices > download it" }))
    Write-Output ("      {0} devices downloaded: {1}" -f $ids.Count, ($ids -join ", "))
} else {
    Show $false "Devices" "none downloaded yet"
}

$keys = Get-ChildItem $env:USERPROFILE -Filter "developer_key*" -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
Show ($null -ne $keys) "Developer key" $(if ($keys) { $keys.FullName } else { "not found near your home folder. VS Code: 'Monkey C: Generate a Developer Key'" })
