#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if ! echo "$BREW_CASKS" | grep -q "^colour-contrast-analyser$"; then
    brew install --cask --adopt colour-contrast-analyser
fi
log_pass "CCA installed"
echo "$BREW_CASK_VERSIONS" | grep "^colour-contrast-analyser " | log_quote || true
