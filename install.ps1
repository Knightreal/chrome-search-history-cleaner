$ErrorActionPreference = "Stop"

$stateDir = Join-Path $env:LOCALAPPDATA "ChromeSearchHistoryCleaner"
$sourceCleaner = Join-Path $PSScriptRoot "search-history-cleaner.ps1"
$cleaner = Join-Path $stateDir "search-history-cleaner.ps1"
$stopFile = Join-Path $stateDir "stop"
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$runName = "ChromeSearchHistoryCleaner"
$runCommand = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$cleaner`""

New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
Remove-Item -LiteralPath $stopFile -Force -ErrorAction SilentlyContinue
Copy-Item -LiteralPath $sourceCleaner -Destination $cleaner -Force
New-ItemProperty -Path $runKey -Name $runName -Value $runCommand -PropertyType String -Force | Out-Null

Start-Process powershell.exe `
    -ArgumentList "-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", "`"$cleaner`"" `
    -WindowStyle Hidden

Write-Output "Chrome search history cleaner installed and started."
