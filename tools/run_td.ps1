param([string]$TdExecutable = 'D:\Anlogic\TD_6.2.1_Engineer_6.2.168.116\bin\td_commands_prompt.exe')
$ErrorActionPreference = 'Stop'
$repoDir = Split-Path -Parent $PSScriptRoot
$mappedDrive = $null
if ($repoDir -match '[^\x00-\x7f]') {
    foreach ($letter in 90..82) {
        $candidate = [char]$letter + ':'
        if (-not (Test-Path ($candidate + '\'))) {
            & subst.exe $candidate $repoDir
            if ($LASTEXITCODE -ne 0) { throw 'Cannot map project path for TD.' }
            $mappedDrive = $candidate
            $repoDir = $candidate + '\'
            break
        }
    }
    if (-not $mappedDrive) { throw 'No free drive letter for the TD project path.' }
}
Push-Location $repoDir
try {
    New-Item -ItemType Directory -Force -Path 'build' | Out-Null
    $startedAt = [DateTime]::UtcNow
    & $TdExecutable 'project/build.tcl' 2>&1 | Tee-Object -FilePath 'build\td_console.log'
    if ($LASTEXITCODE -ne 0) { throw 'TD implementation failed.' }
    $buildLog = Get-Content -LiteralPath 'build\td_console.log' -Raw
    if ($buildLog -match '(?im)\bERROR\b|BUILD_FAILED:') { throw 'TD reported an error.' }
    if ($buildLog -notmatch 'BUILD_COMPLETE:') {
        throw 'TD did not complete implementation.'
    }
    $bitFile = Get-Item -LiteralPath 'build\td\student_music_top.bit'
    if ($bitFile.Length -eq 0 -or $bitFile.LastWriteTimeUtc -lt $startedAt) {
        throw 'TD did not generate a new nonempty bitstream.'
    }
    $maskFile = Get-Item -LiteralPath 'build\td\student_music_top.bmk'
    if ($maskFile.Length -eq 0 -or $maskFile.LastWriteTimeUtc -lt $startedAt) {
        throw 'TD did not generate the matching SRAM readback mask.'
    }
    $timing = Get-Content -LiteralPath 'build\td\implementation.status' -Raw
    $setup = [regex]::Match($timing, 'SWNS:\s*(-?\d+(?:\.\d+)?)ns,\s*STNS:\s*(-?\d+(?:\.\d+)?)ns')
    $hold = [regex]::Match($timing, 'HWNS:\s*(-?\d+(?:\.\d+)?)ns,\s*HTNS:\s*(-?\d+(?:\.\d+)?)ns')
    if (-not $setup.Success -or -not $hold.Success) { throw 'Missing timing status.' }
    foreach ($match in @($setup, $hold)) {
        foreach ($index in 1..2) {
            $value = [double]::Parse($match.Groups[$index].Value, [Globalization.CultureInfo]::InvariantCulture)
            if ($value -lt 0) { throw 'TD implementation violates timing.' }
        }
    }
    Write-Host "IMPLEMENTATION_PASS: $($bitFile.Length) bytes; setup/hold timing satisfied"
} finally {
    Pop-Location
    if ($mappedDrive) { & subst.exe $mappedDrive /d }
}
