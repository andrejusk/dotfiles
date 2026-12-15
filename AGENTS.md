# Agent instructions

Prioritise shell speed, portability, minimal dependencies, accessibility and
idempotency, in that order. Flag conflicts with these decisions.
Prefer clear names. Document manual steps and non-obvious constraints only.

## Shell

- Require Zsh 5.8+. Keep startup under 200 ms and prompt rendering under 0.1 ms.
  Profile startup changes with `ZSH_BENCH=1 zsh`.
- Prefix custom functions with `_dots_`. Use `typeset -g` for globals, `[[ ]]`
  for tests and `(( ))` for arithmetic.
- Lazy-load runtimes. Cache repeated work and invalidate on binary mtime changes.
- Avoid subshells in `precmd`, `preexec` and prompt rendering. Refresh Git status
  asynchronously with fswatch or inotify, not polling.
- Show status above the input line. Keep the last three path components in full.

## Installation

- Support macOS, Debian, Arch, Fedora, Alpine (including iSH) and Codespaces.
  Use GNU Stow for symlinks and the platform's native package manager.
- Manage developer tools through `mise` in `install.d/30-mise.sh`. Avoid duplicate
  tools. Pin versions unless impractical.
- `script/install` sources `install.d/NN-name.sh` in filename order. Reuse its
  `log_*` helpers. Make reruns a no-op. Run one target with `./install <name>`.
- Use `DOTS_OS` (macos, linux) and `DOTS_PKG` (brew, apt, pacman, apk, dnf)
  instead of detecting them again. Check `uname -m` for Apple Silicon.
  Call `log_skip` and return early on unsupported platforms.
- In ephemeral environments (`DOTS_ENV=codespaces`), keep preinstalled tools
  first on PATH and skip runtime installs.
- Gate csearch and its watcher on `DOTS_DEFENDER=1` (managed Macs).

## Tests

Run `./script/test` for Debian. Set `DOCKERFILE` to `Dockerfile.arch` or
`Dockerfile.alpine` for the other CI targets. Add new tools to
`tests/test_binaries.py` for sh, bash and zsh.

## Colours

Use `DOTS_THEME` (dark or light). Map true colour to ANSI 256 when needed.
Pair status colours with symbols and provide ASCII fallbacks without Nerd Fonts.
Prefer teal/orange, blue/yellow or purple/cyan. Never rely on red/green alone.

| Usage | Name | Hex |
|---|---|---|
| Errors / critical | Red | `#F40404` |
| Information / links | Blue | `#0C48CC` |
| Success / active | Teal | `#2CB494` |
| Warnings | Yellow | `#FCFC38` |
| Pending / in-progress | Orange | `#F88C14` |
| Special / features | Purple | `#88409C` |
| Default text | White | `#CCE0D0` |
| Disabled / comments | Grey | `#808080` |
