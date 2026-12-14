---
name: copilot-investigations
description: Check recent investigations for each new question from any directory. Resume a matching topic or start notes for research, debugging, and other work worth resuming.
---

Use `root="${WORKSPACE:-$HOME/Workspace}/copilot-investigations"`. If the workspace
is absent, continue normally. Never create a replacement workspace.

## Select a folder

1. Honour an explicit folder first. Otherwise, if already inside a dated
   investigation, use it unless the user switches topics. Keep the selection
   for follow-ups without searching again.
2. For a new topic, check the 20 most recently edited notes, not the newest
   folder dates. In Zsh, after setting `root`:

   ```zsh
   cd "$root" || exit 1
   notes=(<000000-999999>-*/NOTES.md(N.om[1,20]))
   if (( ${#notes} )); then print -rl -- "${notes[@]}"; fi
   ```

   Compare folder names and use `rg -ilF -e 'distinctive phrase' -- "${notes[@]}"`
   in the same shell with a real identifier or topic phrase. Skip rg for an
   empty list. Exit code 1 from rg means no match. For an exact issue or
   PR URL, also check older dated notes if
   needed. Do not scan artifacts or load unrelated logs.
3. Confirm the same goal or problem from a matching excerpt. Prefer an exact
   reference over recency. A shared repo or service alone is not a match.
   If several plausible matches remain, ask which to resume before writing.
   If lookup fails, do not treat it as a miss or create a duplicate.

## Resume or start

- On a miss, answer quick one-offs normally. Create a folder only for research,
  debugging, or work with evidence, decisions, or next steps worth keeping.
  Respect read-only requests.
- Read the workspace's `AGENTS.md` and apply its investigation instructions.
  For a new topic, choose a short lowercase kebab-case slug and use
  `mkdir "$root/$(date +%y%m%d)-$slug"`. On collision, check the existing
  folder before proceeding. Never overwrite notes. Seed `NOTES.md` immediately
  with a topic heading, the question, relevant references, and the first step.
  Omit secrets and unnecessary personal data.
- Treat the selected folder as the investigation working directory. Use
  absolute paths or explicitly change directory in each shell. Read existing
  `NOTES.md` first, briefly state what you recovered, and verify mutable facts
  before relying on them. Keep notes and scratch files there, but resolve
  project paths and make requested code changes in the original project.
- Continue the user's task in this session. Do not launch another Copilot.
