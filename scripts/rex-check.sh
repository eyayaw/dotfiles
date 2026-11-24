#!/bin/zsh
# Checks the key bindings in ~/.config/rex against the running Rex app. Lists each binding whose
# action neither the app nor the config offers, as when a Rex update renames an action, and each
# key bound twice, where the later binding silently wins. `rex config check` reports neither,
# and the first list needs the running app, which defines most actions. Exits 0 when both lists
# are empty, 1 when not, and 2 when it can't ask Rex or read its answer.
set -uo pipefail

# The CLI inside the app, which updates with it.
rex=${REX:-"/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"}

fail() {
  print -u2 "rex-check: $1"
  exit 2
}

[[ -x $rex ]] || fail "no rex CLI at $rex; set REX to its path"
(( $+commands[jq] )) || fail "needs jq (brew install jq)"

clients=$("$rex" client ls --json) || fail "can't reach the Rex server; open Rex and try again"
unreadable="can't read Rex's JSON; a Rex update may have changed its format"
app=$(jq -r 'first(.clients[] | select(.info.kind == "app")) | .client_id' <<< "$clients") \
  || fail "$unreadable"
[[ -n $app ]] || fail "no Rex app is connected; open Rex and try again"

# REX_CLIENT would send the second request to the app as well, so it is cleared there.
app_actions=$("$rex" -C "$app" actions --json) || fail "lost the Rex app; try again"
config_actions=$(env -u REX_CLIENT "$rex" actions --json) || fail "lost the Rex server; try again"
keymap=$("$rex" keymap --json) || fail "lost the Rex server; try again"

problems=$(jq -r --argjson app "$app_actions" --argjson config "$config_actions" '
  def key: (if .mode then "\(.mode)/" else "" end) + (.keys | join(" "));
  [$app.actions[].name, $config.actions[].name] as $known
  | [.bindings[] | select(.action != null)] as $bindings
  | ($bindings[] | select(IN(.action; $known[]) | not)
      | "unknown action: \(key)  →  \(.action)  (\(.source))"),
    ($bindings | group_by(key)[] | select(length > 1)
      | "bound twice: \(.[0] | key)  →  " + (map("\(.action) (\(.source))") | join(", ")))
' <<< "$keymap") || fail "$unreadable"
count=$(jq '[.bindings[] | select(.action != null)] | length' <<< "$keymap")

print -r -- "$count bindings checked"
[[ -z $problems ]] || { print -r -- "$problems"; exit 1; }
