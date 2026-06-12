param(
    [switch]$Once,
    [string]$UserDataRoot = (Join-Path $env:LOCALAPPDATA "Google\Chrome\User Data"),
    [int]$IntervalSeconds = 1
)

$ErrorActionPreference = "Stop"
$stateDir = Join-Path $env:LOCALAPPDATA "ChromeSearchHistoryCleaner"
$stopFile = Join-Path $stateDir "stop"
New-Item -ItemType Directory -Path $stateDir -Force | Out-Null

$mutex = New-Object System.Threading.Mutex($false, "Local\ChromeSearchHistoryCleaner")
if (-not $mutex.WaitOne(0, $false)) {
    exit 0
}

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class WinSqlite {
    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Unicode)]
    public static extern int sqlite3_open16(string filename, out IntPtr db);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    public static extern int sqlite3_busy_timeout(IntPtr db, int milliseconds);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Ansi)]
    public static extern int sqlite3_exec(
        IntPtr db,
        string sql,
        IntPtr callback,
        IntPtr callbackArgument,
        out IntPtr errorMessage
    );

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    public static extern void sqlite3_free(IntPtr value);

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    public static extern int sqlite3_close(IntPtr db);
}
"@

function Invoke-SafeDelete {
    param(
        [Parameter(Mandatory = $true)][string]$DatabasePath,
        [Parameter(Mandatory = $true)][string]$Sql
    )

    if (-not (Test-Path -LiteralPath $DatabasePath -PathType Leaf)) {
        return
    }

    $database = [IntPtr]::Zero
    $errorMessage = [IntPtr]::Zero

    try {
        if ([WinSqlite]::sqlite3_open16($DatabasePath, [ref]$database) -ne 0) {
            return
        }

        [void][WinSqlite]::sqlite3_busy_timeout($database, 250)
        [void][WinSqlite]::sqlite3_exec(
            $database,
            $Sql,
            [IntPtr]::Zero,
            [IntPtr]::Zero,
            [ref]$errorMessage
        )
    }
    finally {
        if ($errorMessage -ne [IntPtr]::Zero) {
            [WinSqlite]::sqlite3_free($errorMessage)
        }
        if ($database -ne [IntPtr]::Zero) {
            [void][WinSqlite]::sqlite3_close($database)
        }
    }
}

function Clear-ChromeSearchTerms {
    if (-not (Test-Path -LiteralPath $UserDataRoot -PathType Container)) {
        return
    }

    Get-ChildItem -LiteralPath $UserDataRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq "Default" -or $_.Name -like "Profile *" } |
        ForEach-Object {
            Invoke-SafeDelete `
                -DatabasePath (Join-Path $_.FullName "History") `
                -Sql "DELETE FROM keyword_search_terms;"

            Invoke-SafeDelete `
                -DatabasePath (Join-Path $_.FullName "Shortcuts") `
                -Sql "DELETE FROM omni_box_shortcuts WHERE type = 7;"
        }
}

try {
    Remove-Item -LiteralPath $stopFile -Force -ErrorAction SilentlyContinue

    do {
        Clear-ChromeSearchTerms
        if ($Once) {
            break
        }
        Start-Sleep -Seconds $IntervalSeconds
    } while (-not (Test-Path -LiteralPath $stopFile))
}
finally {
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
