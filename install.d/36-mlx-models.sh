#!/usr/bin/env bash

# Opt in to the default model: DOTS_MLX_PULL=1 ./install mlx-models
DOTS_MLX_DEFAULT_MODEL="mlx-community/Devstral-Small-2-24B-Instruct-2512-4bit"

[[ "$DOTS_OS" != "macos" ]] && { log_skip "Not macOS"; return 0; }

if [[ "$(uname -m)" != "arm64" ]]; then
    log_skip "Not Apple Silicon"
    return 0
fi

[[ "$DOTS_ENV" == "codespaces" ]] && { log_skip "Codespaces"; return 0; }

INV="${XDG_CONFIG_HOME:-$HOME/.config}/dev-model/inventory.tsv"
_inv_rows() { grep -v '^[[:space:]]*#' "$INV" 2>/dev/null | grep -v '^[[:space:]]*$'; }

typeset -a MLX_MODELS=()
if [[ -n "${DOTS_MLX_MODELS:-}" ]]; then
    read -ra MLX_MODELS <<< "$DOTS_MLX_MODELS"
elif [[ "${DOTS_MLX_PULL:-}" == "all" ]]; then
    while IFS='|' read -r id _rest; do [[ -n "$id" ]] && MLX_MODELS+=("$id"); done < <(_inv_rows)
elif [[ -n "${DOTS_MLX_TIER:-}" || -n "${DOTS_MLX_TAGS:-}" ]]; then
    while IFS='|' read -r id tier tags _rest; do
        for t in ${DOTS_MLX_TIER:-}; do [[ "$tier" == "$t" ]] && MLX_MODELS+=("$id"); done
        for g in ${DOTS_MLX_TAGS:-}; do [[ ",$tags," == *",$g,"* ]] && MLX_MODELS+=("$id"); done
    done < <(_inv_rows)
elif [[ -n "${DOTS_MLX_PULL:-}" ]]; then
    while IFS='|' read -r id _tier tags _rest; do
        [[ ",$tags," == *",default,"* ]] && MLX_MODELS+=("$id")
    done < <(_inv_rows)
    [[ ${#MLX_MODELS[@]} -eq 0 ]] && MLX_MODELS=("$DOTS_MLX_DEFAULT_MODEL")   # inventory missing
fi

# Tier and tag filters can select the same model.
if [[ ${#MLX_MODELS[@]} -gt 0 ]]; then
    typeset -a _dedup=()
    while IFS= read -r m; do [[ -n "$m" ]] && _dedup+=("$m"); done \
        < <(printf '%s\n' "${MLX_MODELS[@]}" | awk '!seen[$0]++')
    MLX_MODELS=("${_dedup[@]}")
fi

if [[ ${#MLX_MODELS[@]} -eq 0 ]]; then
    log_skip "No models selected — DOTS_MLX_PULL=1|all, DOTS_MLX_TIER=\"s m\", DOTS_MLX_TAGS=agentic, or DOTS_MLX_MODELS=\"id …\""
    return 0
fi

if ! command -v uvx &>/dev/null; then
    log_warn "Skipping model pull: uvx not found (run 35-mlx first)"
    return 0
fi

hf_cache="${HF_HOME:-$HOME/.cache/huggingface}/hub"
for model in "${MLX_MODELS[@]}"; do
    cache_dir="$hf_cache/models--${model//\//--}"
    if [[ -d "$cache_dir" ]]; then
        log_skip "Already cached: $model"
        continue
    fi
    log_info "Pulling $model..."
    HF_HUB_DISABLE_XET=1 uvx --from huggingface_hub hf download "$model" 2>&1 | log_quote
done

log_pass "MLX models ready"
for model in "${MLX_MODELS[@]}"; do
    echo "$model" | log_quote
done
