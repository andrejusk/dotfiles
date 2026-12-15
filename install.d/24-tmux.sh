#!/usr/bin/env bash

[[ "$DOTS_ENV" == "codespaces" ]] && { log_skip "Codespaces"; return 0; }

if ! command -v tmux &> /dev/null; then
    case "$DOTS_PKG" in
        apt)
            sudo apt-get install -qq tmux
            ;;
        pacman)
            sudo pacman -S --noconfirm tmux
            ;;
        brew)
            brew install tmux
            ;;
        *)
            log_warn "Skipping tmux install: no supported package manager found"
            return 0
            ;;
    esac
fi

if command -v cc &> /dev/null && [ -f "$HOME/.tmux/donut.c" ]; then
    if [ ! -f "$HOME/.tmux/donut" ] || [ "$HOME/.tmux/donut.c" -nt "$HOME/.tmux/donut" ]; then
        cc -O2 -o "$HOME/.tmux/donut" "$HOME/.tmux/donut.c" -lm
    fi
fi

if [[ "$DOTS_OS" == "macos" ]] && command -v swiftc &>/dev/null \
    && [[ -f "$HOME/.tmux/theme-watcher.swift" ]]; then
    if [[ ! -f "$HOME/.tmux/theme-watcher" \
        || "$HOME/.tmux/theme-watcher.swift" -nt "$HOME/.tmux/theme-watcher" ]]; then
        swiftc -O "$HOME/.tmux/theme-watcher.swift" -o "$HOME/.tmux/theme-watcher"
    fi
fi

if [[ "$DOTS_OS" == "macos" ]] && command -v swiftc &>/dev/null \
    && [[ -f "$HOME/.tmux/wifi-rssi.swift" ]]; then
    if [[ ! -f "$HOME/.tmux/wifi-rssi" \
        || "$HOME/.tmux/wifi-rssi.swift" -nt "$HOME/.tmux/wifi-rssi" ]]; then
        swiftc -O "$HOME/.tmux/wifi-rssi.swift" -o "$HOME/.tmux/wifi-rssi"
    fi
fi

log_pass "tmux configured"
tmux -V | log_quote

# Clone plugins directly to avoid an interactive prefix + I.
if command -v git &> /dev/null; then
    tmux_plugin_dir="$HOME/.tmux/plugins"
    mkdir -p "$tmux_plugin_dir"

    tmux_plugins=(
        "https://github.com/tmux-plugins/tpm.git"
        "https://github.com/tmux-plugins/tmux-resurrect.git"
        "https://github.com/tmux-plugins/tmux-continuum.git"
    )

    for url in "${tmux_plugins[@]}"; do
        name=$(basename "$url" .git)
        dest="$tmux_plugin_dir/$name"
        if [[ -d "$dest" ]]; then
            git -C "$dest" pull --quiet &
        else
            git clone --depth 1 --quiet "$url" "$dest" &
        fi
    done
    wait

    log_pass "tmux plugins configured"
    for url in "${tmux_plugins[@]}"; do
        name=$(basename "$url" .git)
        echo "$name" | log_quote
    done

    # An empty save can make tmux-resurrect close the only session.
    resurrect_dir="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect"
    if [[ -f "$resurrect_dir/last" && ! -s "$resurrect_dir/last" ]]; then
        rm -f "$resurrect_dir/last"
    fi
else
    log_warn "Skipping tmux plugins: git not found"
fi
