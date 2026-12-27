param(
    [switch]$Full,
    [string]$Engine = 'D:\godot\Godot_v4.6.1-stable_win64.exe\Godot_v4.6.1-stable_win64_console.exe'
)
$ErrorActionPreference = 'Stop'
$originalAppData = $env:APPDATA
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $null = New-Item -ItemType Directory -Force -Path .build
    $env:APPDATA = Join-Path $PWD '.build\verify'
    if ((& $Engine --version) -notmatch '^4\.6\.1\.') { throw 'Expected Godot 4.6.1' }
    $suites = 'aim','animation','boss_cards','cards','checkpoint','close','controls','feedback',
        'hammer','interrupt','ledger','movement','opening','paths','queen','relay','run',
        'totals','trial','waves','draft','embers','forge','trial_save','techniques','links','practice','crossing','decoy','post_dash','banner','openers','pincer','wire','net','lessons','elements','conduit','hare'
    $suites += 'review','gates','retaliate','borrow','loadouts','cardless','wind_counter','solo_practice','mask_traits','bond_effects','resonance'
    $suites += 'roads','terrain','foe_moves'
    $suites += 'outpost','warden','post_shot'
    $suites += 'keeper','bell_lanes','bell_post'
    $suites += 'drill_play','drill_isolation','span_play','span_isolation'
    $suites += 'mirror_play','mirror_state'
    $suites += 'glade_play','glade_save','wisp_play','wisp_save'
    $suites += 'ferry_play','ferry_save','lamp_play','lamp_save'
    $suites += 'shell_play','shell_save'
    $suites += 'thief_play','thief_save'
    $suites += 'valve_play','valve_save'
    $suites += 'cave_play','cave_save','reed_play','reed_save','glint_play','glint_save','free_build','free_play','wind_evolution','wind_evolution_play','return_blade','return_blade_play'
    $suites += 'brute_play','brute_save','star_play','star_save'
    $suites += 'burrow_play','burrow_save'
    $suites += 'wire_play','wire_save'
    $suites += 'coil_play','coil_save'
    if ($Full) { $suites += 'offer_pilot','volley','balance-2','balance-3','balance-4','balance-2-focus' }
    foreach ($suite in $suites) {
        $env:APPDATA = Join-Path $PWD $(if ($suite -eq 'trial_save') { '.build\trial-save-test' } else { '.build\verify' })
        $name, $length, $branch = $suite.Split('-')
        # A script error can interrupt run() before its quit() call.
        $arguments = @('--headless','--quit-after','1000','-s',"tests/$name.gd")
        if ($Full -and $name -eq 'techniques') { $arguments += @('--','--sample') }
        if ($length) { $arguments += @('--',$length) }
        if ($branch) { $arguments += $branch }
        $output = & $Engine @arguments 2>&1
        $output | Set-Content -LiteralPath ".build/verify-$suite.log"
        if ($LASTEXITCODE -ne 0 -or ($output -match 'SCRIPT ERROR|^ERROR:|^FAIL')) {
            $output
            throw "Failed $suite"
        }
        Write-Output "PASS $suite"
    }
    if (!$Full) { return }
    foreach ($length in '2','3','4','2-focus') {
        $runs = Get-Content -Raw ".build/balance-$length.json" | ConvertFrom-Json
        if ($runs.Count -ne 24) { throw 'Incomplete simulation' }
        $won = @($runs | Where-Object win).Count
        $bursts = ($runs | Measure-Object -Property bursts -Sum).Sum
        Write-Output "$length slots | wins $won/24 | ember bursts $bursts"
    }
} finally {
    $env:APPDATA = $originalAppData
    Pop-Location
}
