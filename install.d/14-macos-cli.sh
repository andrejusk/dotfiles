#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

# BSD ls ignores LS_COLORS. Use gls from coreutils.
formulae=(coreutils dockutil)
for formula in "${formulae[@]}"; do
    if ! echo "$BREW_FORMULAE" | grep -q "^${formula}$"; then
        brew install "$formula"
    fi
done
unset formula formulae

log_pass "macOS CLI utilities installed"
echo "$BREW_FORMULA_VERSIONS" | grep -E "^(coreutils|dockutil) " | log_quote || true
