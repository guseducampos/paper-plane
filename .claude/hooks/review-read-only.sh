#!/bin/bash

block() {
    echo "Blocked: the reviewer runs nothing and changes nothing. Allowed from the repo root, one command, no cd, pipes or chaining: git diff, git show, git log, git blame, rg, ls. Put search patterns in single quotes." >&2
    exit 2
}

input=$(cat) || block
command=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || block
[[ -n $command ]] || block
[[ $command != *$'\n'* ]] || block

unquoted=$(sed "s/'[^']*'//g" <<<"$command")
case $unquoted in
    *[\;\|\&\<\>\`\$\(\)\\\"\']*) block ;;
esac

if grep -Eq -e '(^|[[:space:]'\''])--(pre|hostname|ou|ext|textconv)' <<<"$command"; then
    block
fi

read -ra words <<<"$unquoted"
case ${words[0]:-} in
    rg | ls) exit 0 ;;
    git)
        case ${words[1]:-} in
            diff | show | log | blame) exit 0 ;;
        esac
        ;;
esac

block
