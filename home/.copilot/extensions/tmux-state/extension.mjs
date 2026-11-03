import { execFile } from "node:child_process";
import { homedir } from "node:os";
import { join } from "node:path";
import { joinSession } from "@github/copilot-sdk/extension";

const script = join(homedir(), ".tmux", "copilot-state.sh");
const questions = new Set();
let state;
let stopped = false;
let pending = Promise.resolve();

function _dots_set_state(next) {
    if (stopped && next !== "clear") return pending;
    if (questions.size && (next === "working" || next === "waiting")) {
        next = "question";
    }
    if (next === state) return pending;
    state = next;
    pending = pending.then(() =>
        new Promise((resolve) => {
            execFile(script, [next], { timeout: 2000 }, (error) => {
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

function _dots_clear() {
    stopped = true;
    questions.clear();
    return _dots_set_state("clear");
}

const session = await joinSession();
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
