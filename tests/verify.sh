#!/usr/bin/env bash
set -euo pipefail
if (( $# > 1 )) || [[ ${1:-} != '' && $1 != --window ]]; then
    echo 'Usage: tests/verify.sh [--window]' >&2
    exit 2
fi
# shellcheck source=tests/linux_common.sh
source "$(dirname -- "$0")/linux_common.sh"

verify_suite() {
    local suite=$1 log=$1
    shift
    if [[ $1 == --headless ]]; then log+="-headless"; fi
    export XDG_DATA_HOME="$build/data-$log"
    mkdir -p "$XDG_DATA_HOME"
    run_checked "$log" "$engine" --path "$project" "$@" -s "res://tests/$suite.gd"
    if ! grep -Eq 'failures: 0$' "$build/$log.log"; then
        echo "未完成测试，详见 $build/$log.log" >&2
        exit 1
    fi
    echo "PASS $log"
}

for suite in solo_build solo_weapon solo_sound solo_forms solo_crossbows solo_play solo_tiers solo_pressure solo_surge solo_raids solo_enemies solo_swarm solo_captain night_play night_weapons night_paths night_talents night_forms night_reactions night_range night_flank night_hammer night_hammer_shell night_hammer_tower night_hammer_drill night_creatures night_pincer night_escape night_escort night_crossfire night_clash night_king night_king_hunt night_recap night_shell night_snare night_web night_web_burn night_web_drill night_heal_cut night_tower_cut night_arrow_cut night_reaver night_reaver_cut night_reaver_drill night_arrow_drill night_frost_fuse night_tower_fuse night_panther_lane night_grass_ember night_grass_shatter night_fox_parry night_fox_return night_wire_charge night_double_charge night_fire_charge night_wings night_fire_guard night_sweep night_chime night_duet night_sweep_grass night_bat night_bat_shell night_mouse night_mouse_wall night_ember; do
    verify_suite "$suite" --headless --quit-after 400
done
if [[ ${1:-} == --window ]]; then
    args=(--resolution 960x540)
    if [[ -n ${DISPLAY_DRIVER:-} ]]; then args+=(--display-driver "$DISPLAY_DRIVER"); fi
    verify_suite solo_play "${args[@]}" --audio-driver Dummy
    verify_suite solo_tiers "${args[@]}" --audio-driver Dummy
    verify_suite solo_pressure "${args[@]}" --audio-driver Dummy
    verify_suite solo_surge "${args[@]}" --audio-driver Dummy
    verify_suite solo_raids "${args[@]}" --audio-driver Dummy
    verify_suite solo_enemies "${args[@]}" --audio-driver Dummy
    verify_suite linux_desktop "${args[@]}"
    verify_suite night_play "${args[@]}" --audio-driver Dummy
    verify_suite night_range "${args[@]}" --audio-driver Dummy
    verify_suite night_flank "${args[@]}" --audio-driver Dummy
    verify_suite night_hammer "${args[@]}" --audio-driver Dummy
    verify_suite night_hammer_shell "${args[@]}" --audio-driver Dummy
    verify_suite night_hammer_tower "${args[@]}" --audio-driver Dummy
    verify_suite night_hammer_drill "${args[@]}" --audio-driver Dummy
    verify_suite night_creatures "${args[@]}" --audio-driver Dummy
    verify_suite night_pincer "${args[@]}" --audio-driver Dummy
    verify_suite night_escape "${args[@]}" --audio-driver Dummy
    verify_suite night_crossfire "${args[@]}" --audio-driver Dummy
    verify_suite night_clash "${args[@]}" --audio-driver Dummy
    verify_suite night_king "${args[@]}" --audio-driver Dummy
    verify_suite night_king_hunt "${args[@]}" --audio-driver Dummy
    verify_suite night_recap "${args[@]}" --audio-driver Dummy
    verify_suite night_shell "${args[@]}" --audio-driver Dummy
    verify_suite night_snare "${args[@]}" --audio-driver Dummy
    verify_suite night_web "${args[@]}" --audio-driver Dummy
    verify_suite night_web_burn "${args[@]}" --audio-driver Dummy
    verify_suite night_web_drill "${args[@]}" --audio-driver Dummy
    verify_suite night_heal_cut "${args[@]}" --audio-driver Dummy
    verify_suite night_wings "${args[@]}" --audio-driver Dummy
    verify_suite night_fire_guard "${args[@]}" --audio-driver Dummy
    verify_suite night_sweep "${args[@]}" --audio-driver Dummy
    verify_suite night_chime "${args[@]}" --audio-driver Dummy
    verify_suite night_duet "${args[@]}" --audio-driver Dummy
    verify_suite night_reaver "${args[@]}" --audio-driver Dummy
    verify_suite night_reaver_cut "${args[@]}" --audio-driver Dummy
    verify_suite night_reaver_drill "${args[@]}" --audio-driver Dummy
    verify_suite night_arrow_drill "${args[@]}" --audio-driver Dummy
    verify_suite night_frost_fuse "${args[@]}" --audio-driver Dummy
    verify_suite night_tower_fuse "${args[@]}" --audio-driver Dummy
    verify_suite night_panther_lane "${args[@]}" --audio-driver Dummy
    verify_suite night_grass_ember "${args[@]}" --audio-driver Dummy
    verify_suite night_grass_shatter "${args[@]}" --audio-driver Dummy
    verify_suite night_fox_parry "${args[@]}" --audio-driver Dummy
    verify_suite night_fox_return "${args[@]}" --audio-driver Dummy
    verify_suite night_wire_charge "${args[@]}" --audio-driver Dummy
    verify_suite night_double_charge "${args[@]}" --audio-driver Dummy
    verify_suite night_fire_charge "${args[@]}" --audio-driver Dummy
    verify_suite night_tower_cut "${args[@]}" --audio-driver Dummy
    verify_suite night_arrow_cut "${args[@]}" --audio-driver Dummy
    verify_suite night_ember "${args[@]}" --audio-driver Dummy
    verify_suite night_mouse_wall "${args[@]}" --audio-driver Dummy
    verify_suite night_mouse "${args[@]}" --audio-driver Dummy
    verify_suite night_bat_shell "${args[@]}" --audio-driver Dummy
    verify_suite night_bat "${args[@]}" --audio-driver Dummy
    verify_suite night_sweep_grass "${args[@]}" --audio-driver Dummy
    echo "窗口截图保存在 $project/.build"
fi
