#!/usr/bin/env bash

find "${HOME:?}/.cache" -mindepth 1 -maxdepth 1 \
    ! -name 'wallpaper-thumbs' \
    ! -name 'mesa_shader_cache*' \
    ! -name 'radv_builtin_shaders*' \
    -exec rm -rf -- {} +

pkexec /usr/bin/bash -c '
    pacman -Scc --noconfirm
    rm -rf -- /var/cache/pacman/pkg /var/log/journal/* /root/.cache
    rm -rf -- /tmp/.* /tmp/*
' || exit

notify-send -i "$HOME/.config/quickshell/assets/icons/info.svg" "System" "Reboot required"
