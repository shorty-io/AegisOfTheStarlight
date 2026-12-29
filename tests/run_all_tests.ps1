param(
	[string]$GodotBin = "Godot_v4.8-stable_win64_console.exe",
	[string]$Filter = "test_*.gd"
)

# One-command headless Godot test runner for Aegis of the Starlight.
# Usage: .\tests\run_all_tests.ps1
#        .\tests\run_all_tests.ps1 -Filter "test_mission_*.gd"

$ErrorActionPreference = "Continue"
$projectRoot = Split-Path -Parent $PSScriptRoot
$tests = Get-ChildItem -Path $PSScriptRoot -Filter $Filter | Sort-Object Name

$passedSuites = 0
$failedSuites = 0

foreach ($t in $tests) {
	$out = & $GodotBin --headless --path $projectRoot --script "tests/$($t.Name)" 2>&1 | Out-String
	$exitCode = $LASTEXITCODE
	$errs = ([regex]::Matches($out, '\[FAIL\]|FAIL:|SCRIPT ERROR|Parse Error')).Count
	$summary = ($out -split "`n" | Where-Object { $_ -match 'passed|PASS:|FAILED' } | Select-Object -Last 1)
	$summaryText = if ($summary) { ($summary -replace "`r", "").Trim() } else { "(no summary)" }
	if ($exitCode -eq 0 -and $errs -eq 0) {
		$passedSuites++
		Write-Host ("[PASS] {0,-38} {1}" -f $t.Name, $summaryText) -ForegroundColor Green
	} else {
		$failedSuites++
		Write-Host ("[FAIL] {0,-38} exit={1} errs={2}  {3}" -f $t.Name, $exitCode, $errs, $summaryText) -ForegroundColor Red
	}
}

Write-Host ""
Write-Host ("TOTAL SUITES: {0} passed, {1} failed" -f $passedSuites, $failedSuites)
exit $(if ($failedSuites -eq 0) { 0 } else { 1 })
