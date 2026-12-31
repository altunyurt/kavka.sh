#!/bin/sh
# picker.sh - scope helper for the fzf history picker.
#   load COUNT [SCOPE_FILE [QUERY]]
#                                query.sh for the whole distinct set;
#                                target of reload-sync (start + every
#                                scope switch) and the per-keystroke
#                                change:reload. QUERY ranks prefix >
#                                whole-word > substring (empty =
#                                newest-first, newest-first inside tiers).
#                                CWD/SESSION come from SCOPE_FILE (two
#                                lines; missing = global).
#   switch SCOPE_FILE CWD SESSION PROMPT COUNT
#                                F6/F7/F8 target: rewrite SCOPE_FILE,
#                                print change-prompt+reload-sync.
# The scope lives in a temp file because fzf runs the transform in a
# subshell — the widget shell can't see mutated state. Exit codes are
# not part of the protocol; the printed action string is the contract.

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

mode=$1
case "$mode" in
    load)
        count=$2
        scope_file=${3:-}
        query=${4:-}
        ;;
    switch)
        scope_file=$2
        cwd=$3
        session=$4
        prompt=$5
        count=$6
        # The new scope is applied before the reload below reads it.
        # {q} is fzf's current query: the reload re-ranks for it too.
        printf '%s\n%s\n' "$cwd" "$session" > "$scope_file"
        printf 'change-prompt(%s> )+reload-sync:%s/picker.sh load %s %s {q}\n' \
            "$prompt" "$SCRIPT_DIR" "$count" "$scope_file"
        exit 0
        ;;
    *)
        exit 0
        ;;
esac

case "$count" in '' | *[!0-9]*) count=0 ;; esac

# Scope: two lines from SCOPE_FILE (cwd, session); unreadable = global.
# Both lines come from ONE fd — reopening between reads would get line 1
# twice (cwd leaking into session).
cwd=
session=
if [ -n "$scope_file" ] && [ -r "$scope_file" ]; then
    exec 3< "$scope_file"
    IFS= read -r cwd <&3 || true
    IFS= read -r session <&3 || true
    exec 3<&-
fi

exec "$SCRIPT_DIR/query.sh" "$count" rank "$query" "$cwd" "$session"
