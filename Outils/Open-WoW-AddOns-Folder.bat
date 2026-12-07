<# : batch part (double-click) - runs the PowerShell part below
@echo off
set "WOW_SCRIPT=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText($env:WOW_SCRIPT))"
exit /b
#>

# ---------------------------------------------------------------------------
# Finds the World of Warcraft Interface\AddOns folder, whatever the drive or
# install path, and opens it in File Explorer.
# Handles Retail, Classic, PTR, Beta, Forever and any other (_xxx_) version.
# ---------------------------------------------------------------------------
$ErrorActionPreference = 'SilentlyContinue'
$Host.UI.RawUI.WindowTitle = 'WoW AddOns Folder'
Write-Host ''
Write-Host '  Looking for World of Warcraft...' -ForegroundColor Cyan

$roots = New-Object System.Collections.Generic.List[string]
function Add-Root([string]$p) {
    if (-not $p) { return }
    $p = $p.Trim().Trim('"').TrimEnd('\')
    if (-not (Test-Path -LiteralPath $p -PathType Container)) { return }
    # If pointing at _retail_ / _classic_ ..., go up to the root folder
    if ((Split-Path $p -Leaf) -like '_*_') { $p = Split-Path $p -Parent }
    if (-not $roots.Contains($p)) { $roots.Add($p) }
}

# 1) Registry (Battle.net install)
$keys = @(
    'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft',
    'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft'
)
foreach ($k in $keys) {
    $item = Get-ItemProperty -LiteralPath $k
    if ($item) { Add-Root $item.InstallPath; Add-Root $item.InstallLocation }
}

# 2) Common locations on every drive
$drives = [IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and ($_.DriveType -eq 'Fixed' -or $_.DriveType -eq 'Removable') }
$common = @('World of Warcraft', 'Program Files (x86)\World of Warcraft', 'Program Files\World of Warcraft',
            'Games\World of Warcraft', 'Battle.net\World of Warcraft', 'Blizzard\World of Warcraft',
            'Program Files (x86)\Battle.net\World of Warcraft')
foreach ($d in $drives) { foreach ($c in $common) { Add-Root (Join-Path $d.RootDirectory.FullName $c) } }

# 3) Nothing found: wider search (3 levels deep)
if ($roots.Count -eq 0) {
    Write-Host '  Deep search on all drives (this may take a moment)...' -ForegroundColor DarkGray
    foreach ($d in $drives) {
        Get-ChildItem -LiteralPath $d.RootDirectory.FullName -Directory -Depth 2 -Filter 'World of Warcraft' -Force |
            ForEach-Object { Add-Root $_.FullName }
    }
}

# Installed game versions (_retail_, _classic_, _ptr_, ...)
$labels = @{ '_retail_' = 'Retail'; '_classic_' = 'Classic'; '_classic_era_' = 'Classic Era';
             '_ptr_' = 'PTR'; '_xptr_' = 'PTR (xptr)'; '_beta_' = 'Beta'; '_classic_ptr_' = 'Classic PTR'; '_forever_' = 'Forever' }
$found = @()
foreach ($r in $roots) {
    Get-ChildItem -LiteralPath $r -Directory | Where-Object { $_.Name -like '_*_' } | ForEach-Object {
        $hasExe = Get-ChildItem -LiteralPath $_.FullName -Filter 'Wow*.exe' -File
        if ($hasExe -or (Test-Path -LiteralPath (Join-Path $_.FullName 'Interface'))) {
            $label = $labels[$_.Name]; if (-not $label) { $label = $_.Name.Trim('_') }
            $found += [pscustomobject]@{ Label = $label; AddOns = (Join-Path $_.FullName 'Interface\AddOns') }
        }
    }
}

if ($found.Count -eq 0) {
    Write-Host ''
    Write-Host '  World of Warcraft was not found on this PC.' -ForegroundColor Red
    Write-Host '  Open Battle.net > WoW > gear icon > "Show in Explorer",'
    Write-Host '  then go to _retail_\Interface\AddOns.'
    Write-Host ''
    Read-Host '  Press Enter to close' | Out-Null
    exit
}

$choice = $found[0]
if ($found.Count -gt 1) {
    Write-Host ''
    Write-Host '  Several WoW versions found:' -ForegroundColor Yellow
    for ($i = 0; $i -lt $found.Count; $i++) {
        Write-Host ('   [{0}] {1,-12} {2}' -f ($i + 1), $found[$i].Label, $found[$i].AddOns)
    }
    Write-Host ''
    $n = Read-Host '  Number to open (Enter = 1)'
    if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $found.Count) { $choice = $found[[int]$n - 1] }
}

# Create the AddOns folder if it doesn't exist yet (WoW never launched)
if (-not (Test-Path -LiteralPath $choice.AddOns)) { New-Item -ItemType Directory -Path $choice.AddOns -Force | Out-Null }

Write-Host ''
Write-Host ('  Opening: ' + $choice.AddOns) -ForegroundColor Green
Write-Host '  Copy the addon folders here, then type /reload in game.'
if ($env:WOW_NOOPEN -ne '1') { Start-Process explorer.exe -ArgumentList ('"' + $choice.AddOns + '"') }
Start-Sleep -Seconds 3
