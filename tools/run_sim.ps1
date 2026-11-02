param(
    [string]$VivadoBin = 'D:\Xilinx\Vivado\2018.3\bin',
    [string[]]$TestBench
)
$ErrorActionPreference = 'Stop'
$repoDir = Split-Path -Parent $PSScriptRoot
$mappedDrive = $null
$savedTemp = $env:TEMP
$savedTmp = $env:TMP
if ($repoDir -match '[^\x00-\x7f]') {
    foreach ($letter in 90..82) {
        $candidate = [char]$letter + ':'
        if (-not (Test-Path ($candidate + '\'))) {
            & subst.exe $candidate $repoDir
            if ($LASTEXITCODE -ne 0) { throw 'Cannot map project path for the simulator.' }
            $mappedDrive = $candidate
            $repoDir = $candidate + '\'
            break
        }
    }
    if (-not $mappedDrive) { throw 'No free drive letter for the simulator path.' }
}
try {
$simDir = Join-Path $repoDir 'build\sim'
New-Item -ItemType Directory -Force -Path $simDir | Out-Null
$tempDir = Join-Path $simDir 'tmp'
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
$env:TEMP = $tempDir
$env:TMP = $tempDir
$rtl = @(Get-ChildItem -LiteralPath (Join-Path $repoDir 'rtl') -Filter '*.v' | Sort-Object Name)
$benches = @(Get-ChildItem -LiteralPath (Join-Path $repoDir 'tb') -Filter 'tb_*.sv' | Sort-Object Name)
if ($TestBench) { $benches = @($benches | Where-Object { $_.BaseName -in $TestBench }) }
if ($benches.Count -eq 0) { throw 'No test benches found.' }
foreach ($bench in $benches) {
    $top = $bench.BaseName
    $benchDir = Join-Path $simDir $top
    New-Item -ItemType Directory -Force -Path $benchDir | Out-Null
    Push-Location $benchDir
    try {
        $sources = @($rtl | ForEach-Object FullName) + @($bench.FullName)
        & (Join-Path $VivadoBin 'xvlog.bat') --sv @sources 2>&1 | Tee-Object -FilePath compile.log
        if ($LASTEXITCODE -ne 0) { throw "Compilation failed: $top" }
        & (Join-Path $VivadoBin 'xelab.bat') $top -debug typical -mt off -s $top 2>&1 | Tee-Object -FilePath elaborate.log
        if ($LASTEXITCODE -ne 0) { throw "Elaboration failed: $top" }
        $signals = @('rst_n','reset_n','async_rst_n','synced_rst_n','key_n','restart','press','track','note','gate','step_index','loop_pulse','beep','digits','seg_n','digit_en','rgb','rgb_low','rgb_high')
        $waveCommands = @('open_vcd waveform.vcd')
        foreach ($signal in $signals) {
            $waveCommands += ('if {[llength [get_objects -quiet /' + $top + '/' + $signal + ']] > 0} {log_vcd /' + $top + '/' + $signal + '}')
        }
        if ($top -eq 'tb_student_music_top') {
            foreach ($signal in @('track','note','gate','step_index','loop_pulse','digits','restart','press','rst_n')) {
                $waveCommands += ('log_vcd /' + $top + '/dut/' + $signal)
            }
        }
        if ($top -eq 'tb_tone_generator') {
            $waveCommands += @('run 10 ms','close_vcd','run all','quit')
        } else {
            $waveCommands += @('run all','close_vcd','quit')
        }
        $waveCommands |
            Set-Content -LiteralPath run.tcl -Encoding ascii
        & (Join-Path $VivadoBin 'xsim.bat') $top -tclbatch run.tcl 2>&1 | Tee-Object -FilePath simulate.log
        if ($LASTEXITCODE -ne 0) { throw "Simulation failed: $top" }
        $log = Get-Content -LiteralPath simulate.log -Raw
        if ($log -match '(?im)^\s*(Fatal:|ERROR:|FAIL\b)' -or $log -notmatch '\bPASS\b') {
            throw "Self-check did not pass: $top"
        }
        Write-Host "VERIFIED $top"
    } finally {
        Pop-Location
    }
}
Write-Host "ALL_TESTS_PASS: $($benches.Count) benches"
} finally {
    $env:TEMP = $savedTemp
    $env:TMP = $savedTmp
    if ($mappedDrive) { & subst.exe $mappedDrive /d }
}
