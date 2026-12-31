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
    # Legacy menu, sharing, trial and rotating deck fixtures are tied to v0.58.0.
    $suites = 'solo_build','solo_weapon','solo_sound','solo_forms','solo_crossbows','solo_play','solo_tiers','solo_pressure','solo_surge','solo_raids','solo_enemies','solo_swarm','solo_captain','night_play','night_weapons','night_paths','night_talents','night_forms','night_reactions','night_range','night_flank','night_hammer','night_hammer_shell','night_hammer_tower','night_hammer_drill','night_creatures','night_pincer','night_escape','night_escort','night_crossfire','night_clash','night_king','night_king_hunt','night_recap','night_shell','night_snare','night_web','night_web_burn','night_web_drill','night_heal_cut','night_tower_cut','night_arrow_cut','night_reaver','night_reaver_cut','night_reaver_drill','night_arrow_drill','night_frost_fuse','night_tower_fuse','night_panther_lane','night_grass_ember','night_grass_shatter','night_fox_parry','night_fox_return','night_wire_charge','night_double_charge','night_fire_charge','night_wings','night_fire_guard','night_sweep','night_chime','night_duet','night_sweep_grass','night_bat','night_bat_shell','night_mouse','night_mouse_wall','night_ember','unified','round_formations','waves_play','partner_attack','crow_links','crow_links_play','fox_links','fox_links_play','wolf_links','wolf_links_play','stag_links','stag_links_play','mask_growth','focused_forms','focused_play','growth_trial','growth_trial_play','lance','lance_play','lance_echo','lance_echo_play','hook_reversal','hook_reversal_play','tide_tow','tide_tow_play','resonance','pendulum','pendulum_play','mirror_guard','mirror_guard_play','quarry','quarry_play','bell_quarry','bell_quarry_play','grass_reaction','grass_play','grass_wire','grass_wire_play','ferry_brand','ferry_brand_play','twin_scythe','twin_scythe_play','puppeteer','puppeteer_play','star_relic','star_relic_play','post_sentry','post_sentry_play','cave_partner','cave_partner_play','tide_sail','tide_sail_play','bell_sail','bell_sail_play','fire_cart','fire_cart_play','windmill','windmill_play','loom_spiders','loom_spiders_play','reed_route','reed_route_play','thin_ice','thin_ice_play','gravity_well','gravity_well_play','bell_well','bell_well_play','briar','briar_play','ward_lantern','ward_lantern_play','bamboo','bamboo_play','forge_shift','forge_shift_play','bell_forge','bell_forge_play','honey','honey_play','moon_shoal','moon_shoal_play','lantern_river','lantern_river_play','gale_pass','gale_pass_play','bell_gale','bell_gale_play','bell_river','bell_river_play','roller','roller_play','breach_alley','breach_alley_play','bell_alley','bell_alley_play','bell_roller','bell_roller_play','imprint','imprint_play','bell_imprint','bell_imprint_play','drum','drum_play','mist_grove','mist_grove_play','resin_slope','resin_slope_play','twin_tomb','twin_tomb_play','moon_maw','moon_maw_play','sunken_dock','sunken_dock_play','bell_dock','bell_dock_play','bell_tomb','bell_tomb_play','storm_marsh','storm_marsh_play','powder_store','powder_store_play','saw_hall','saw_hall_play','bell_saw','bell_saw_play','eclipse_court','eclipse_court_play','silent_hall','silent_hall_play','bell_powder','bell_powder_play','rope_bridge','rope_bridge_play','feather_hill','feather_hill_play','wind_market','wind_market_play'
    if ($Full) { $suites += 'aim','wind_counter','mask_traits','bond_effects' }
    foreach ($suite in $suites) {
        $env:APPDATA = Join-Path $PWD ".build\verify-$suite"
        $arguments = @('--headless','--quit-after','400','-s',"tests/$suite.gd")
        $output = & $Engine @arguments 2>&1
        $output | Set-Content -LiteralPath ".build/verify-$suite.log"
        if ($LASTEXITCODE -ne 0 -or ($output -match 'SCRIPT ERROR|^ERROR:|^FAIL')) {
            $output
            throw "Failed $suite"
        }
        Write-Output "PASS $suite"
    }
} finally {
    $env:APPDATA = $originalAppData
    Pop-Location
}
