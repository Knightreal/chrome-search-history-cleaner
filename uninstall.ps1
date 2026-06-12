$ErrorActionPreference = "Stop"

$stateDir = Join-Path $env:LOCALAPPDATA "ChromeSearchHistoryCleaner"
$stopFile = Join-Path $stateDir "stop"
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$runName = "ChromeSearchHistoryCleaner"

New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
New-Item -ItemType File -Path $stopFile -Force | Out-Null
Remove-ItemProperty -Path $runKey -Name $runName -ErrorAction SilentlyContinue

Write-Output "Chrome search history cleaner disabled. It will stop within a few seconds."
