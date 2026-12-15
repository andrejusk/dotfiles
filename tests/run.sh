#!/usr/bin/env bash
set -euo pipefail

# Use mise's Python even when offline.
export UV_PYTHON_PREFERENCE=system
export UV_PYTHON_DOWNLOADS=never

bash -l -c "uv sync && uv run pytest"
