#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if ! echo "$BREW_CASKS" | grep -q "^github-copilot-app$"; then
    brew install --cask --adopt github-copilot-app
fi
log_pass "GitHub Copilot app installed"
echo "$BREW_CASK_VERSIONS" | grep "^github-copilot-app " | log_quote || true

if ! echo "$BREW_CASKS" | grep -q "^copilot-cli$"; then
    brew install --cask copilot-cli
fi
log_pass "GitHub Copilot CLI installed"
copilot --version 2>/dev/null | log_quote || true
