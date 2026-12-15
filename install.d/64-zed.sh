#!/usr/bin/env bash

# Install OpenCode from Zed's `zed: acp registry` command.
[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if ! echo "$BREW_CASKS" | grep -q "^zed$"; then
    brew install --cask --adopt zed
fi
log_pass "Zed installed"
echo "$BREW_CASK_VERSIONS" | grep "^zed " | log_quote || true
