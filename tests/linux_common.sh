#!/usr/bin/env bash
# Shared setup for the Linux test and export scripts.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tools="$root/.build/godot-4.6.1"
engine=${GODOT:-"$tools/Godot_v4.6.1-stable_linux.x86_64"}
if [[ -z ${GODOT:-} && ! -x $engine ]]; then engine=godot; fi
engine=$(command -v "$engine") || { echo '请设置 GODOT 指向 Godot 4.6.1。' >&2; exit 1; }
engine=$(realpath "$engine")
if [[ $("$engine" --version) != 4.6.1.* ]]; then
    echo '需要 Godot 4.6.1，请用 GODOT 指定路径。' >&2
    exit 1
fi

template=${GODOT_TEMPLATE:-"$tools/linux_release.x86_64"}
if [[ -z ${GODOT_TEMPLATE:-} && ! -f $template ]]; then
    template="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.6.1.stable/linux_release.x86_64"
fi
mkdir -p "$root/.build"
build=$(mktemp -d "$root/.build/linux.XXXXXXXX")
echo "构建日志保存在 $build"
# Import only a copy. This also isolates res://.build test saves from other runs.
project="$build/project"
mkdir -p "$project/dist" "$project/.build"
touch "$project/dist/.gdignore"
cp -R "$root"/{art,data,scripts,tests,project.godot,main.tscn,solo.tscn,export_presets.cfg} "$project/"
export XDG_CONFIG_HOME="$build/config" XDG_CACHE_HOME="$build/cache" XDG_DATA_HOME="$build/data"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

run_checked() {
    local log="$build/$1.log"
    shift
    if ! timeout 90s "$@" >"$log" 2>&1 || grep -Eq 'SCRIPT ERROR|^ERROR:|^FAIL' "$log"; then
        tail -n 40 "$log" >&2
        echo "检查失败，详见 $log" >&2
        exit 1
    fi
}

run_checked import "$engine" --headless --path "$project" --import
