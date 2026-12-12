#!/bin/zsh
set -eu

launcher_dir="${0:A:h}/src/XIVLauncher.Core/dist/osx-arm64"
if [[ ! -x "$launcher_dir/XIVLauncher.Core" ]]; then
    print -u2 -- "找不到启动器：$launcher_dir"
    exit 1
fi

cd -- "$launcher_dir"
exec env -u XL_SKIP_GAME_UPDATE_CHECK ./XIVLauncher.Core
