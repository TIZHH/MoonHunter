#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/linux_common.sh
source "$(dirname -- "$0")/linux_common.sh"
version=$(awk -F'"' '/^config\/version=/{print $2}' "$project/project.godot")
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || ! grep -Fq "$version" "$root/试玩说明.txt"; then
    echo '请检查工程版本和试玩说明。' >&2
    exit 1
fi
name="MoonHunter-$version-Linux-x86_64"
dist="$root/dist"
archive="$dist/$name.tar.gz"
if [[ -e $archive ]]; then
    echo "保留已有试玩包，停止打包 $archive" >&2
    exit 1
fi
if [[ ! -f $template ]]; then
    echo '缺少 Godot 4.6.1 Linux x86_64 发布模板，可用 GODOT_TEMPLATE 指定路径。' >&2
    exit 1
fi
templates="$XDG_DATA_HOME/godot/export_templates/4.6.1.stable"
mkdir -p "$templates" "$build/$name" "$build/unpack"
install -m 755 "$template" "$templates/linux_release.x86_64"
if [[ $("$templates/linux_release.x86_64" --version) != 4.6.1.* ]]; then
    echo '需要 Godot 4.6.1 的发布模板。' >&2
    exit 1
fi
run_checked notices "$engine" --headless --path "$project" -s res://tests/licenses.gd
exe=MoonHunter.x86_64
run_checked export "$engine" --headless --path "$project" --export-release Linux "$build/$name/$exe"
rm "$templates/linux_release.x86_64"
for json in "$project"/data/*.json; do
    grep -Fq "Storing File: res://data/${json##*/}" "$build/export.log" || {
        echo "试玩包缺少 ${json##*/}" >&2
        exit 1
    }
done
chmod 755 "$build/$name/$exe"
cp "$project/dist/Godot-Notices.txt" "$root/art/linux_fonts/OFL.txt" "$root/试玩说明.txt" "$root/LICENSE" "$build/$name/"
tar -C "$build" -czf "$build/$name.tar.gz" "$name"
tar -C "$build/unpack" -xzf "$build/$name.tar.gz"
package="$build/unpack/$name"
diff -qr "$build/$name" "$package"
test -x "$package/$exe"
# Run the extracted binary from outside the source tree, without the editor.
args=(--verbose --quit-after 120)
if [[ -n ${DISPLAY_DRIVER:-} ]]; then
    args+=(--display-driver "$DISPLAY_DRIVER")
elif [[ -z ${WAYLAND_DISPLAY:-} && -z ${DISPLAY:-} ]]; then
    args+=(--headless)
fi
(cd "$build/unpack" && run_checked startup "$package/$exe" "${args[@]}")
for resource in scripts/solo_game.gdc art/linux_fonts/{body.otf,bold.otf,title.otf,star.ttf}; do
    if ! grep -Fq "res://$resource" "$build/startup.log"; then
        echo "试玩包没有加载 $resource，详见 $build/startup.log" >&2
        exit 1
    fi
done
mkdir -p "$dist"
touch "$dist/.gdignore"
ln "$build/$name.tar.gz" "$archive"
mv -f "$build/$name/$exe" "$dist/$exe"
rm -r "$build/unpack"
echo "本机启动 $dist/$exe"
sha256sum "$archive"
