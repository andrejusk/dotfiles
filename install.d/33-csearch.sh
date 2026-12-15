#!/usr/bin/env bash

# bootstrap-workspace.sh and find-in-files build the initial indexes.
[[ -z "$DOTS_DEFENDER" ]] && { log_skip "No enforced Defender (rg is fast here)"; return 0; }

if ! command -v cindex &>/dev/null; then
    log_skip "codesearch not installed (run ./install mise first)"
    return 0
fi
if [[ ! -x "$HOME/.local/bin/csearch-watch" ]]; then
    log_skip "csearch-watch not stowed (run ./install stow first)"
    return 0
fi

# fswatch has no mise backend.
if ! echo "$BREW_FORMULAE" | grep -q "^fswatch$"; then
    log_info "Installing fswatch..."
    brew install fswatch
fi
echo "$BREW_FORMULA_VERSIONS" | grep -E "^fswatch " | log_quote || true

# launchd does not expand $HOME.
LABEL="uk.andrejus.csearch-watch"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
WATCH="$HOME/.local/bin/csearch-watch"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/csearch"
mkdir -p "$HOME/Library/LaunchAgents" "$CACHE"

cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$LABEL</string>
    <key>ProgramArguments</key>
    <array><string>$WATCH</string></array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>HOME</key><string>$HOME</string>
        <key>PATH</key><string>$HOME/.local/bin:$HOME/.local/share/mise/shims:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><true/>
    <key>ProcessType</key><string>Background</string>
    <key>LowPriorityIO</key><true/>
    <key>Nice</key><integer>10</integer>
    <key>StandardOutPath</key><string>$CACHE/watch.log</string>
    <key>StandardErrorPath</key><string>$CACHE/watch.log</string>
</dict>
</plist>
PLIST_EOF

uid=$(id -u)
launchctl bootout "gui/$uid/$LABEL" 2>/dev/null || true
if launchctl bootstrap "gui/$uid" "$PLIST" 2>/dev/null; then
    log_pass "csearch-watch LaunchAgent loaded (auto-refresh active)"
elif launchctl unload "$PLIST" 2>/dev/null; launchctl load -w "$PLIST" 2>/dev/null; then
    log_pass "csearch-watch LaunchAgent loaded (auto-refresh active)"
else
    log_warn "Could not load $LABEL; load manually: launchctl bootstrap gui/$uid $PLIST"
fi
unset LABEL PLIST WATCH CACHE uid
