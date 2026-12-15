#!/usr/bin/env python3
from shutil import which
from typing import List, Text
from subprocess import run
import pytest
import os
import platform


def in_path(binary: Text) -> bool:
    return which(binary) is not None


def in_shell_path(shell: Text, binary: Text) -> bool:
    command = f"{shell} -c 'command -v {binary}'"
    try:
        result = run(command, shell=True)
        return result.returncode == 0
    except Exception:
        return False


shells: List[Text] = [
    "sh",
    "bash",
    "zsh",
]

binaries: List[Text] = [
    *shells,
    "git",
    "gh",
    "terraform",
    "docker" if not os.environ.get("SKIP_DOCKER_CONFIG") else None,
    "mise",
    "fastfetch",
    "hyperfine",
    "cmatrix",
    "az",
    "redis-cli",
    "redis-server",
    "python",
    "python3",
    "pip",
    "pip3",
    "uv",
    "node",
    "npm",
    "fzf",
    "zoxide",
    "rg",
    "tmux",
    "macmon" if platform.system() == "Darwin" and platform.machine() == "arm64" else None,
]
binaries = [binary for binary in binaries if binary is not None]


@pytest.mark.parametrize("shell", shells)
def test_shells(shell: Text):
    assert in_path(shell)


@pytest.mark.parametrize("binary", binaries)
@pytest.mark.parametrize("shell", shells)
def test_binaries(shell: Text, binary: Text):
    assert in_shell_path(shell, binary)
