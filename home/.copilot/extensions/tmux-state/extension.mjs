import { execFile } from "node:child_process";
import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { joinSession } from "@github/copilot-sdk/extension";
import { _dots_tab_name } from "./tab-name.mjs";

const script = join(homedir(), ".tmux", "copilot-state.sh");
const tab = process.env.DOTS_COPILOT_TAB;
const questions = new Set();
let state;
let stopped = false;
let pending = Promise.resolve();

function _dots_run(next, ...args) {
    pending = pending.then(() =>
        new Promise((resolve) => {
            execFile(script, [next, ...args], { timeout: 2000 }, (error) => {
                if (error) {
                    console.error(`tmux-state: ${error.message}`);
                    if (state === next) state = undefined;
                }
                resolve();
            });
        })
    );
    return pending;
}

function _dots_set_state(next) {
    if (stopped && next !== "clear") return pending;
    if (questions.size && (next === "working" || next === "waiting")) {
        next = "question";
    }
    if (next === state) return pending;
    state = next;
    return _dots_run(next);
}

function _dots_clear() {
    stopped = true;
    questions.clear();
    return _dots_set_state("clear");
}

const session = await joinSession();
// Resumed sessions need not emit a title change.
if (tab === "session") {
    let title;
    try {
        const workspace = session.workspacePath ?? join(homedir(), ".copilot", "session-state", session.sessionId);
        const yaml = readFileSync(join(workspace, "workspace.yaml"), "utf8");
        title = yaml.match(/^name: (.+)$/m)?.[1] ?? yaml.match(/^summary: (.+)$/m)?.[1];
    } catch {
        // A new session may not have a workspace file yet.
    }
    _dots_run("title", _dots_tab_name(title ?? ""));
} else if (tab) {
    _dots_run("title", _dots_tab_name(tab));
}
session.on((event) => {
    if (event.type === "tool.execution_start" && event.data.toolName === "ask_user") {
        questions.add(event.data.toolCallId);
        return _dots_set_state("question");
    }
    if (event.type === "tool.execution_complete" && questions.delete(event.data.toolCallId)) {
        return _dots_set_state("working");
    }
    if (event.agentId || event.data.parentToolCallId) return;

    switch (event.type) {
        case "session.title_changed":
            if (!stopped && tab === "session") return _dots_run("title", _dots_tab_name(event.data.title));
            break;
        case "user.message":
        case "assistant.turn_start":
            return _dots_set_state("working");
        case "session.idle":
            // A turn ending is not idle while agents or attached shells remain.
            if (state !== "error") return _dots_set_state("waiting");
            break;
        case "session.error":
            return _dots_set_state("error");
        case "session.shutdown":
            return _dots_clear();
    }
});

process.once("SIGTERM", () => {
    _dots_clear().then(() => process.exit(0));
});
