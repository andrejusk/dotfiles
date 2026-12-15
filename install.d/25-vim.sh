#!/usr/bin/env bash

[[ "$DOTS_ENV" == "codespaces" ]] && { log_skip "Codespaces"; return 0; }

vim_pack_dir="$HOME/.vim/pack/plugins/start"
mkdir -p "$HOME/.vim/pack/plugins/start"

vim_plugins=(
    "https://github.com/airblade/vim-gitgutter.git"
    "https://github.com/tpope/vim-commentary.git"
    "https://github.com/tpope/vim-surround.git"
)

for url in "${vim_plugins[@]}"; do
    name=$(basename "$url" .git)
    dest="$vim_pack_dir/$name"
    if [[ -d "$dest" ]]; then
        git -C "$dest" pull --quiet &
    else
        git clone --depth 1 --quiet "$url" "$dest" &
    fi
done
wait

log_pass "vim plugins configured"
# Minimal CI images may not include Vim.
if command -v vim &>/dev/null; then
    vim --version 2>/dev/null | sed -n '1p' | log_quote
fi
