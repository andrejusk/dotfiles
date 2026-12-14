import json
import os
import shutil
import subprocess
import time
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "home/.tmux/copilot-state.sh"
EXTENSION = (
    Path(__file__).parents[1] / "home/.copilot/extensions/tmux-state/extension.mjs"
)


def write_executable(path, content):
    path.write_text(content)
    path.chmod(0o755)


def run_state(tmp_path, active):
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    tmux_log = tmp_path / "tmux.log"
    sound_log = tmp_path / "sound.log"
    sound_file = tmp_path / "ding.aiff"
    sound_file.touch()

    write_executable(
        bin_dir / "tmux",
        """#!/bin/sh
printf '%s\n' "$*" >> "$TMUX_TEST_LOG"
[ "$1" = display-message ] && printf '%s\n' "$TMUX_TEST_ACTIVE"
""",
    )
    write_executable(
        bin_dir / "afplay",
        """#!/bin/sh
printf '%s\n' "$*" >> "$COPILOT_SOUND_TEST_LOG"
""",
    )

    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{bin_dir}:{env['PATH']}",
            "TMUX": "/tmp/tmux-test/default,1,0",
            "TMUX_PANE": "%1",
            "TMUX_TEST_LOG": str(tmux_log),
            "TMUX_TEST_ACTIVE": active,
            "COPILOT_SOUND_FILE": str(sound_file),
            "COPILOT_SOUND_TEST_LOG": str(sound_log),
        }
    )
    subprocess.run([str(SCRIPT), "waiting"], env=env, check=True)

    for _ in range(20):
        if sound_log.exists():
            break
        time.sleep(0.01)
    return tmux_log.read_text(), sound_log.read_text() if sound_log.exists() else ""


def test_inactive_handover_marks_unread_and_plays_sound(tmp_path):
    tmux_log, sound_log = run_state(tmp_path, "0")

    assert "@copilot_unread 1" in tmux_log
    assert "-v 0.5" in sound_log


def test_active_handover_does_not_mark_unread_or_play_sound(tmp_path):
    tmux_log, sound_log = run_state(tmp_path, "1")

    assert "@copilot_unread 1" not in tmux_log
    assert sound_log == ""


def test_topic_overrides_generated_titles_until_session_exit():
    server = ["tmux", "-L", f"dots-topic-{os.getpid()}"]
    socket, pane = (
        subprocess.check_output(
            [
                *server,
                "-f",
                "/dev/null",
                "new-session",
                "-dP",
                "-F",
                "#{socket_path} #{pane_id}",
                "sleep 30",
            ],
            text=True,
        )
        .strip()
        .rsplit(" ", 1)
    )
    env = dict(os.environ, TMUX=f"{socket},1,0", TMUX_PANE=pane)

    def name():
        return subprocess.check_output(
            [*server, "display-message", "-p", "-t", pane, "#W"], text=True
        ).strip()

    try:
        subprocess.run([SCRIPT, "topic", "tmux-tabs"], env=env, check=True)
        subprocess.run([SCRIPT, "title", "generated"], env=env, check=True)
        assert name() == "tmux-tabs"
        subprocess.run([SCRIPT, "clear"], env=env, check=True)
        subprocess.run([SCRIPT, "title", "next"], env=env, check=True)
        assert name() == "next"
    finally:
        subprocess.run([*server, "kill-server"], check=True)


def run_events(tmp_path, events, burst=False, terminate=False, tab=""):
    extension = tmp_path / "extension.mjs"
    shutil.copyfile(EXTENSION, extension)
    shutil.copyfile(EXTENSION.with_name("tab-name.mjs"), tmp_path / "tab-name.mjs")
    sdk = tmp_path / "node_modules/@github/copilot-sdk"
    sdk.mkdir(parents=True)
    (sdk / "package.json").write_text(
        json.dumps({"type": "module", "exports": {"./extension": "./extension.mjs"}})
    )
    (sdk / "extension.mjs").write_text("""
const listeners = [];
export async function joinSession() {
    return { workspacePath: process.env.HOME, on: (listener) => listeners.push(listener) };
}
export async function emit(event) {
    for (const listener of listeners) await listener(event);
}
""")
    script = tmp_path / ".tmux/copilot-state.sh"
    script.parent.mkdir()
    write_executable(
        script,
        """#!/bin/sh
[ "$COPILOT_STATE_TEST_BURST" = 1 ] && [ "$1" = working ] && sleep 0.03
printf '%s\\n' "$*" >> "$COPILOT_STATE_TEST_LOG"
""",
    )
    driver = tmp_path / "driver.mjs"
    driver.write_text("""
import { readFileSync } from "node:fs";
import { emit } from "@github/copilot-sdk/extension";
await import("./extension.mjs");
const events = JSON.parse(readFileSync(0, "utf8"));
const snapshots = [];
if (process.env.COPILOT_STATE_TEST_BURST === "1") {
    await Promise.all(events.map(emit));
} else {
    for (const event of events) {
        await emit(event);
        const states = readFileSync(process.env.COPILOT_STATE_TEST_LOG, "utf8").trim().split("\\n");
        snapshots.push(states.at(-1));
    }
}
process.stdout.write(JSON.stringify(snapshots));
if (process.env.COPILOT_STATE_TEST_TERMINATE === "1") process.emit("SIGTERM");
""")
    log = tmp_path / "state.log"
    log.touch()
    env = os.environ.copy()
    env.update(
        {
            "HOME": str(tmp_path),
            "DOTS_COPILOT_TAB": tab,
            "COPILOT_STATE_TEST_LOG": str(log),
            "COPILOT_STATE_TEST_BURST": "1" if burst else "0",
            "COPILOT_STATE_TEST_TERMINATE": "1" if terminate else "0",
        }
    )
    result = subprocess.run(
        ["node", str(driver)],
        input=json.dumps(events),
        capture_output=True,
        text=True,
        check=True,
        timeout=10,
        env=env,
    )
    assert result.stderr == ""
    return log.read_text().splitlines(), json.loads(result.stdout)


def event(kind, data=None, **actor):
    return {"type": kind, "data": data or {}, **actor}


def test_investigation_tab_uses_saved_name_then_live_parent_title(tmp_path):
    (tmp_path / "workspace.yaml").write_text("summary: Old summary\nname: Tab names\n")
    states, _ = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event("session.title_changed", {"title": "Worker"}, agentId="worker"),
            event("session.title_changed", {"title": "Shorten tmux titles"}),
            event("assistant.turn_start"),
        ],
        tab="session",
    )

    assert states == ["title tab-names", "working", "title tmux"]


def test_new_tab_prefers_issue_numbers_and_distinctive_words(tmp_path):
    states, _ = run_events(
        tmp_path,
        [
            event("session.title_changed", {"title": title})
            for title in (
                "Investigate GitHub Issue 12345",
                "Review Open Issues",
                "Explore GitHub Copilot Editor Settings",
                "Review https://github.com/example/repo/pull/123",
            )
        ],
        tab="session",
    )
    assert states == [
        "title new",
        "title #12345",
        "title open",
        "title editor",
        "title #123",
    ]


def test_dated_tab_keeps_its_topic_when_the_session_title_changes(tmp_path):
    states, _ = run_events(
        tmp_path,
        [event("session.title_changed", {"title": "Another topic"})],
        tab="240101-copilot-sample",
    )
    assert states == ["title sample"]


def test_copilot_wrapper_names_investigation_tabs(tmp_path):
    root = tmp_path / "copilot-investigations"
    (root / "240101-tab-names").mkdir(parents=True)
    result = subprocess.run(
        [
            "zsh",
            "-fc",
            """
        source "$1"
        TMUX=test TMUX_PANE=%3
        tmux() { if [[ $1 == rename-window ]]; then print -r -- "$@"; fi }
        gh() { print -r -- "dynamic=${DOTS_COPILOT_TAB:-off}"; }
        copilot
        cd 240101-tab-names
        copilot
        """,
            "zsh",
            str(SCRIPT.parents[1] / ".aliases"),
        ],
        cwd=root,
        capture_output=True,
        text=True,
        check=True,
    )
    assert result.stdout.splitlines() == [
        "rename-window -t %3 -- new",
        "dynamic=session",
        "rename-window -t %3 -- tab-names",
        "dynamic=240101-tab-names",
    ]


def test_parent_and_worker_stops_stay_busy_until_the_whole_session_is_idle(tmp_path):
    states, snapshots = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event("subagent.started", {"agentId": "first"}),
            event("subagent.started", {"agentId": "second"}),
            event("assistant.turn_end"),
            event("assistant.idle"),
            event("subagent.completed", {"agentId": "first"}),
            event("session.idle", agentId="first"),
            event("assistant.turn_end", agentId="second"),
            event("assistant.idle", agentId="second"),
            event("subagent.completed", {"agentId": "second"}),
            event("system.notification", {"type": "agent_completed"}),
            event("assistant.turn_start"),
            event("assistant.turn_end"),
            event("session.idle"),
        ],
    )

    assert snapshots[:-1] == ["working"] * 13
    assert states == ["working", "waiting"]


def test_attached_shell_work_stays_busy_after_the_parent_turn_ends(tmp_path):
    states, snapshots = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event("tool.execution_start", {"toolName": "bash", "toolCallId": "shell"}),
            event("tool.execution_complete", {"toolCallId": "shell", "success": True}),
            event("assistant.turn_end"),
            event("assistant.idle"),
            event("system.notification", {"type": "shell_completed"}),
            event("assistant.turn_start"),
            event("session.idle"),
        ],
    )

    assert snapshots[:-1] == ["working"] * 7
    assert states == ["working", "waiting"]


def test_automatic_continuation_restores_busy_without_a_user_prompt(tmp_path):
    states, _ = run_events(
        tmp_path,
        [
            event("user.message"),
            event("assistant.turn_start"),
            event("session.idle"),
            event("assistant.turn_start"),
            event("assistant.turn_start"),
            event("session.idle"),
        ],
    )

    assert states == ["working", "waiting", "working", "waiting"]


def test_questions_stay_visible_until_all_answers_or_failures_return(tmp_path):
    states, snapshots = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event(
                "tool.execution_start",
                {"toolName": "ask_user", "toolCallId": "first"},
                agentId="worker",
            ),
            event("assistant.turn_start"),
            event(
                "tool.execution_start", {"toolName": "ask_user", "toolCallId": "second"}
            ),
            event("tool.execution_complete", {"toolCallId": "first", "success": True}),
            event(
                "tool.execution_complete", {"toolCallId": "second", "success": False}
            ),
            event("session.idle"),
        ],
    )

    assert snapshots[1:5] == ["question"] * 4
    assert states == ["working", "question", "working", "waiting"]


def test_errors_survive_idle_and_shutdown_ignores_late_activity(tmp_path):
    states, _ = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event("session.error"),
            event("session.idle"),
            event("assistant.turn_start", agentId="worker"),
            event("assistant.turn_start", {"parentToolCallId": "legacy-worker"}),
            event("assistant.turn_start"),
            event("session.idle"),
            event("session.shutdown"),
            event("assistant.turn_start"),
        ],
    )

    assert states == ["working", "error", "working", "waiting", "clear"]


def test_rapid_events_update_the_indicator_in_order(tmp_path):
    states, _ = run_events(
        tmp_path,
        [
            event("assistant.turn_start"),
            event("session.idle"),
            event("assistant.turn_start"),
            event("session.idle"),
        ],
        burst=True,
    )

    assert states == ["working", "waiting", "working", "waiting"]


def test_extension_shutdown_clears_the_indicator(tmp_path):
    states, _ = run_events(tmp_path, [event("assistant.turn_start")], terminate=True)

    assert states == ["working", "clear"]
