#!/usr/bin/env bash

if [[ "$DOTS_ENV" != "codespaces" ]] && ! command -v stow &> /dev/null; then
    case "$DOTS_PKG" in
        apt)
            sudo apt-get install -qq stow
            ;;
        pacman)
            sudo pacman -S --noconfirm stow
            ;;
        brew)
            brew install stow
            ;;
        *)
            log_warn "Skipping stow install: no supported package manager found"
            return 0
            ;;
    esac
fi

root_dir=${DOTFILES:-$(dirname "$(dirname "$(dirname "$(realpath "$0")")")")}

_dots_link_tree() {
    local source_dir=$1
    local target_dir=$2
    local source_path target_path
    local -a entries

    shopt -s dotglob nullglob
    entries=("$source_dir"/*)
    shopt -u dotglob nullglob

    for source_path in "${entries[@]}"; do
        case "${source_path##*/}" in
            .git|.gitignore|.gitmodules) continue ;;
        esac

        target_path="$target_dir/${source_path##*/}"

        if [[ -L "$target_path" ]]; then
            [[ "$(readlink "$target_path")" == "$source_path" ]] || \
                ln -sfn "$source_path" "$target_path"
        elif [[ ! -e "$target_path" ]]; then
            ln -s "$source_path" "$target_path"
        elif [[ -d "$source_path" && -d "$target_path" ]]; then
            _dots_link_tree "$source_path" "$target_path"
        else
            log_error "Cannot link $target_path: existing path is not managed by dotfiles"
            return 1
        fi
    done
}

rm -f "$HOME/.bash_profile"
rm -f "$HOME/.bashrc"
rm -f "$HOME/.gitconfig"
rm -f "$HOME/.gitconfig.local"
rm -f "$HOME/.gitconfig.work"
rm -f "$HOME/.profile"
rm -f "$HOME/.zshrc"
rm -f "$HOME/.p10k.zsh"
rm -f "$HOME/.ssh/config"

mkdir -p "$HOME/.config"
mkdir -p "$HOME/.ssh"
# Create real directories so Stow cannot symlink runtime state into the repo.
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.config/zed"
mkdir -p "$HOME/.config/opencode"
mkdir -p "$HOME/.copilot/hooks" "$HOME/.copilot/extensions"
if [[ "$DOTS_ENV" == "codespaces" ]]; then
    # Avoid installing Stow through apt on every new Codespace.
    _dots_link_tree "$root_dir/home" "$HOME"
else
    stow --dir="$root_dir" --target="$HOME" home
fi

# Use the Git identity provided by Codespaces.
if [[ "$DOTS_ENV" == "codespaces" ]]; then
    rm -f "$HOME/.gitconfig.local"
fi

rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/dots/path"

# Do not write compiled files into the Codespaces checkout.
if [[ "$DOTS_ENV" != "codespaces" ]] && command -v zsh &>/dev/null; then
    zsh -c '
        for f in ~/.zsh/*.zsh ~/.aliases ~/.profile(N); do
            [[ $f.zwc -nt $f ]] || zcompile "$f" 2>/dev/null
        done
    '
fi

rm -f "${XDG_CACHE_HOME:-$HOME/.cache}"/dots/{fzf,mise,zoxide}.zsh{,.zwc}

unset -f _dots_link_tree

if [[ "$DOTS_ENV" == "codespaces" ]]; then
    log_pass "dotfiles linked"
else
    log_pass "stow linked"
    stow --version | log_quote
fi
