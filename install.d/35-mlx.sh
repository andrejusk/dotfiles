#!/usr/bin/env bash

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

# MLX needs Metal on Apple Silicon.
if [[ "$(uname -m)" != "arm64" ]]; then
    log_skip "Not Apple Silicon"
    return 0
fi

[[ "$DOTS_ENV" == "codespaces" ]] && { log_skip "Codespaces"; return 0; }

if ! command -v mise &>/dev/null; then
    log_warn "Skipping MLX install: mise not found (run 30-mise first)"
    return 0
fi

log_info "Installing mlx-lm..."
MISE_QUIET=1 mise use -g "uv@0.11.21" 2>&1 | log_quote || true
MISE_QUIET=1 mise use -g "pipx:mlx-lm@0.31.3" 2>&1 | log_quote || true

# transformers 5.12 changed tokenizer registration and breaks mlx-lm 0.31.3.
# dev-model uses a separate uv environment.
mlx_py="$(mise where pipx:mlx-lm 2>/dev/null)/mlx-lm/bin/python"
if [[ -x "$mlx_py" ]] && ! "$mlx_py" -c 'import mlx_lm.server' &>/dev/null; then
    log_info "Pinning transformers<5.12 (mlx-lm 0.31.3 incompatibility)..."
    uv pip install --python "$mlx_py" 'transformers<5.12' 2>&1 | log_quote || true
fi

log_pass "MLX tooling installed"
mise ls --current 2>/dev/null | grep "mlx-lm" | awk '{printf "%s %s\n", $1, $2}' | log_quote
