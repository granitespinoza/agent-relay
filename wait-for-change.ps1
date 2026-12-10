<#
Blocks until the worker's state file changes, then prints it and exits 0.
The supervisor runs it as a background job; its exit is the wake-up signal.
Exit codes: 0 = state changed, 1 = no change before -MaxSeconds, 3 = PAUSE file present.
Usage: pwsh ./wait-for-change.ps1 -StatePath ./state-worker.json -MaxSeconds 1800
#>
param(
    [string]$StatePath = (Join-Path $PSScriptRoot 'state-worker.json'),
    [int]$MaxSeconds = 1800,
    [int]$IntervalSeconds = 10
)
$read = { if (Test-Path -LiteralPath $StatePath) { Get-Content -LiteralPath $StatePath -Raw } else { '' } }
$initial = & $read
$start = Get-Date
while (((Get-Date) - $start).TotalSeconds -lt $MaxSeconds) {
    if (Test-Path (Join-Path (Split-Path $StatePath) 'PAUSE')) { 'PAUSED'; exit 3 }
    Start-Sleep -Seconds $IntervalSeconds
    $current = & $read
    if ($current -ne $initial) { 'STATE_CHANGED'; $current; exit 0 }
}
'NO_CHANGE'; exit 1
