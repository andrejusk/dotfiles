#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

fonts_list=(
    font-fira-mono-nerd-font
    font-fira-code-nerd-font
    font-monaspace-nf
)

fonts_missing=false
for font in "${fonts_list[@]}"; do
    if ! echo "$BREW_CASKS" | grep -q "^$font$"; then
        fonts_missing=true
        break
    fi
done

if [[ "$fonts_missing" == "true" ]]; then
    for font in "${fonts_list[@]}"; do
        if ! echo "$BREW_CASKS" | grep -q "^$font$"; then
            brew install --cask --adopt "$font"
        fi
    done
fi

unset fonts_list fonts_missing
log_pass "Nerd Fonts installed"
