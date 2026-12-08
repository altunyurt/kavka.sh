#!/bin/sh
# t-picker.sh — the picker's ranking contract: exact matches first, fuzzy
# matches after, each group newest-first (the daemon sends newest-first;
# the `rank` query promotes the exact row; fzf must not reorder).
. "$(dirname "$0")/lib.sh"

# All three shell integrations must share the same ranking flags.
# --no-sort keeps the server's order; fzf's score ordering must not
# come back (it reorders fuzzy matches by match quality, not by date).
for f in functions.bash functions.zsh functions.fish; do
    t_begin "$f: picker keeps the server's order"
    # The flag sits on its own line in the invocation (a comment may
    # legitimately mention removed flags).
    if grep -q -- '^ *--no-sort' "$KAVKASH_DIR/$f"; then
        t_ok
    else
        t_fail "--no-sort missing — score ordering would break the date order"
    fi
    t_begin "$f: score tiebreak removed"
    if grep -q -- '--tiebreak=length,index' "$KAVKASH_DIR/$f"; then
        t_fail "--tiebreak=length,index must stay removed"
    else
        t_ok
    fi
    t_begin "$f: every keystroke re-ranks with the current query"
    if grep -q -- 'change:first+reload:.*{q}' "$KAVKASH_DIR/$f"; then
        t_ok
    else
        t_fail "missing change:first+reload:…{q} binding"
    fi
done

# Behavioural check with fzf itself: given the server's order for a query
# (exact row first, then newest-first), --no-sort must keep it verbatim,
# including when the empty query shows the plain newest-first list.
if command -v fzf > /dev/null 2>&1; then
    sep=$(printf '\037')
    # Server order for query "ls": exact first, then fuzzy newest-first.
    rows=" meta${sep}ls${sep}1
 meta${sep}ls -la${sep}3
 meta${sep}ls -l${sep}2"
    # Server order for the empty query: plain newest-first.
    rows_empty=" meta${sep}ls -la${sep}3
 meta${sep}ls -l${sep}2
 meta${sep}ls${sep}1"

    # --filter prints whole rows (--accept-nth only applies to an
    # interactive accept), so pull field 2 out here.
    field2() { awk -v s="$sep" 'BEGIN { FS = s } { print $2 }' | sed -n "$1p"; }

    t_begin "picker: exact row stays first, fuzzy rows stay newest-first"
    got=$(printf '%s\n' "$rows" | fzf --filter 'ls' \
        --no-sort --delimiter "$sep" --nth 2 --with-nth 1,2 --accept-nth 2)
    t_eq "ls" "$(printf '%s\n' "$got" | field2 1)" "exact match is first"
    t_eq "ls -la" "$(printf '%s\n' "$got" | field2 2)" "newest fuzzy row is second"

    t_begin "picker: empty query keeps newest-first order"
    # For the empty query the server sends plain date order.
    got=$(printf '%s\n' "$rows_empty" | fzf --filter '' \
        --no-sort --delimiter "$sep" --nth 2 --with-nth 1,2 --accept-nth 2)
    t_eq "ls -la" "$(printf '%s\n' "$got" | field2 1)" "newest row stays first"
else
    echo "t-picker.sh: fzf not installed — skipped behavioural checks" >&2
fi

t_summary
