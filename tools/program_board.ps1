param(
    [ValidateSet('Program','Verify','Status','Flash','VerifyFlash','Refresh')][string]$Operation = 'Program',
    [string]$BwExecutable = 'D:\Anlogic\TD_6.2.1_Engineer_6.2.168.116\bin\bw_commands_prompt.exe',
    [ValidateRange(0,15)][int]$Cable = 0,
    [ValidateRange(30,300)][int]$TimeoutSeconds = 90,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
$Operation = switch ($Operation.ToLowerInvariant()) {
    'program' { 'Program' }
    'verify' { 'Verify' }
    'status' { 'Status' }
    'flash' { 'Flash' }
    'verifyflash' { 'VerifyFlash' }
    'refresh' { 'Refresh' }
}
if ($Operation -eq 'Flash' -and -not $PSBoundParameters.ContainsKey('TimeoutSeconds')) { $TimeoutSeconds = 300 }
$repoDir = Split-Path -Parent $PSScriptRoot
$required = @('release\student_music_top.bit','release\student_music_top.bmk',
              'tools\check_done_eg4x20.svf','project\program_board.tcl')
foreach ($relative in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $repoDir $relative))) { throw "Missing $relative" }
}
if (-not (Test-Path -LiteralPath $BwExecutable)) { throw 'BitWizard is not installed at the specified path.' }
if ($CheckOnly) { Write-Host "BOARD_FILES_CHECK_PASS: $Operation"; return }
$mappedDrive = $null
$keepMappedDrive = $false
$saved = @{}
foreach ($name in @('DIGITAL_BOARD_ROOT','DIGITAL_BOARD_OPERATION','DIGITAL_BOARD_CABLE')) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
}
try {
    if ($repoDir -match '[^\x00-\x7f]') {
        foreach ($letter in 90..82) {
            $candidate = [char]$letter + ':'
            if (-not (Test-Path ($candidate + '\'))) {
                & subst.exe $candidate $repoDir
                if ($LASTEXITCODE -ne 0) { throw 'Cannot map the project path.' }
                $mappedDrive = $candidate
                $repoDir = $candidate + '\'
                break
            }
        }
        if (-not $mappedDrive) { throw 'No free drive letter.' }
    }
    $env:DIGITAL_BOARD_ROOT = $repoDir.Replace('\','/')
    $env:DIGITAL_BOARD_OPERATION = $Operation
    $env:DIGITAL_BOARD_CABLE = [string]$Cable
    $logDir = Join-Path $repoDir 'build\hardware'
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
    $stdout = Join-Path $logDir ($Operation.ToLowerInvariant() + '.stdout.log')
    $stderr = Join-Path $logDir ($Operation.ToLowerInvariant() + '.stderr.log')
    $scriptFile = (Join-Path $repoDir 'project\program_board.tcl').Replace('\','/')
    $process = Start-Process -FilePath $BwExecutable -ArgumentList @('"' + $scriptFile + '"') `
        -WorkingDirectory $repoDir -WindowStyle Hidden -RedirectStandardOutput $stdout `
        -RedirectStandardError $stderr -PassThru
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        try {
            $process.Kill()
            if (-not $process.WaitForExit(5000)) { $keepMappedDrive = $true }
        } catch { $keepMappedDrive = $true }
        if ($keepMappedDrive) { Write-Warning 'Windows did not release the stalled download process; its drive mapping is retained.' }
        throw 'USB operation timed out; inspect the download log before retrying.'
    }
    $log = (Get-Content -LiteralPath $stdout -Raw) + (Get-Content -LiteralPath $stderr -Raw)
    Write-Output $log
    if ($process.ExitCode -ne 0 -or $log -match '\bERROR\b|BOARD_OPERATION_FAILED' -or
        $log -notmatch ('BOARD_' + $Operation + '_PASS')) {
        throw 'Board operation did not pass.'
    }
} finally {
    foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
    if ($mappedDrive -and -not $keepMappedDrive) { & subst.exe $mappedDrive /d }
}
