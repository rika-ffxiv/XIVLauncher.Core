#!/bin/zsh
set -eu

launcher_dir="${0:A:h}/src/XIVLauncher.Core/dist/osx-arm64"
if [[ ! -x "$launcher_dir/XIVLauncher.Core" ]]; then
    print -u2 -- "找不到启动器：$launcher_dir"
    exit 1
fi

print -- "临时跳过游戏补丁检查。请确认客户端版本已与服务器匹配。"
print -- "关闭此启动器后，用原来的入口启动即可恢复正常补丁检查。"
cd -- "$launcher_dir"
exec env XL_SKIP_GAME_UPDATE_CHECK=1 ./XIVLauncher.Core
