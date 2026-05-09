#!/bin/bash
# Thin launcher for launchd → run_skill_improvement_loop.py
#
# Install as launchd agent:
#   cp launchd/com.trade-analysis.skill-improvement.plist ~/Library/LaunchAgents/
#   launchctl load ~/Library/LaunchAgents/com.trade-analysis.skill-improvement.plist
#   launchctl list | grep skill-improvement
#
# Manual dry-run test:
#   launchctl start com.trade-analysis.skill-improvement
#   # or: bash scripts/run_skill_improvement.sh --dry-run

export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:${HOME}/.local/bin:/usr/local/bin:$PATH"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/.." || exit 1

command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 1; }

# Skip if last run was less than 48 hours ago (every-2-days cadence)
STATE_FILE="logs/.skill_improvement_state.json"
if [ -f "$STATE_FILE" ]; then
    LAST_RUN=$(python3 -c "
import json, sys
from datetime import datetime, timezone
d = json.load(open('$STATE_FILE'))
h = d.get('history', [])
if h:
    ts = datetime.fromisoformat(h[-1]['timestamp'].replace('Z', '+00:00'))
    now = datetime.now(timezone.utc)
    print((now - ts).total_seconds())
else:
    print(99999)
" 2>/dev/null)
    if python3 -c "import sys; sys.exit(0 if float('${LAST_RUN:-99999}') >= 172800 else 1)"; then
        : # 48+ hours passed, proceed
    else
        echo "Last run was less than 48 hours ago (${LAST_RUN}s). Skipping."
        exit 0
    fi
fi

# Load project-level .envrc (sets GH_TOKEN for the correct GitHub account)
if command -v direnv &>/dev/null && [ -f .envrc ]; then
    eval "$(direnv export bash 2>/dev/null)"
fi

python3 scripts/run_skill_improvement_loop.py "$@"
