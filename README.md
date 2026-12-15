# andrejusk/dotfiles

[![Dotfiles CI status badge](https://github.com/andrejusk/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/andrejusk/dotfiles/actions/workflows/ci.yml)

Dotfiles and install scripts for my development environment 🛠️ 📂️ 🚀

## Usage

Run `./install` to install or update everything, or `./install git tmux`
for [selected targets](install.d/).

Without a checkout, [review the setup script](script/setup-new) before running it.
On [iSH](https://ish.app/), run `apk add bash curl` first.

    curl -fsSL https://raw.githubusercontent.com/andrejusk/dotfiles/HEAD/script/setup-new | bash

## Keyboard shortcuts

| Key | Action |
|-----|--------|
| `^B` | Switch Git branches |
| `^E` | Edit a file (`^G` repo, `^L` folder, `^Y` copy contents) |
| `^F` | Search files and open a match |
| `^G` | Connect to an SSH host or Codespace (local only) |
| `^J` | Jump to a directory |
| `^K` | Look up a command |
| `^N` | Create or attach to a tmux session |
| `^O` | Open the repo, PR, issues or Actions on GitHub |
| `^P` | Switch projects |
| `^Q` | Browse commits and diffs |
| `^R` | Search command history |
| `^S` | Resume a Copilot session (`^G` all, `^L` current folder) |
| `^X` | Select a process to terminate |
| `^Y` | Preview and apply a Git stash |
