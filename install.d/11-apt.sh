#!/usr/bin/env bash

[[ "$DOTS_PKG" != "apt" ]] && { log_skip "Not using apt"; return 0; }

apt_packages=(
    build-essential
    ca-certificates
    curl
    gnupg
    gnupg2
    wget
)

# Skip the slow dpkg scan on preconfigured Codespaces images.
if [[ "$DOTS_ENV" == "codespaces" ]]; then
    log_skip "Core apt packages provided by Codespaces"
    unset apt_packages
    return 0
fi

sudo apt-get update -qq

if dpkg -s "${apt_packages[@]}" &>/dev/null; then
    apt --version | log_quote
    return 0
fi

sudo apt-get install -qq "${apt_packages[@]}"

unset apt_packages

log_pass "apt packages installed"
apt --version | log_quote
