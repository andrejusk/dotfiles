#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if ! echo "$BREW_CASKS" | grep -q "^keycastr$"; then
    brew install --cask --adopt keycastr
fi
log_pass "KeyCastr installed"
echo "$BREW_CASK_VERSIONS" | grep "^keycastr " | log_quote || true
