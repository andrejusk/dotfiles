#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if ! echo "$BREW_CASKS" | grep -q "^rectangle$"; then
    brew install --cask --adopt rectangle
fi
log_pass "Rectangle installed"
echo "$BREW_CASK_VERSIONS" | grep "^rectangle " | log_quote || true

_rect_changed=0
_rect_set() {  # key type value human-label
    if [[ "$(defaults read com.knollsoft.Rectangle "$1" 2>/dev/null)" != "$3" ]]; then
        defaults write com.knollsoft.Rectangle "$1" "$2" "$3"
        _rect_changed=1
        log_pass "Rectangle $4"
    else
        log_skip "Rectangle $4 already set"
    fi
}

_rect_set gapSize -float 8 "gap = 8px"

# acrossAndResize (3): left/right repeats switch displays; others resize.
_rect_set subsequentExecutionMode -int 3 "repeated commands = across-monitor + resize"

if [[ "$_rect_changed" == 1 ]] && pgrep -x Rectangle >/dev/null; then
    osascript -e 'quit app "Rectangle"' 2>/dev/null || true
    sleep 1
    open -a Rectangle 2>/dev/null || true
fi
