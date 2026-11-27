#!/bin/zsh
# Tests the actions in ~/.config/rex: runs each one on throwaway git repos and writes what it did
# (the panes it opens, the commands it runs, what it asks, its errors) to rex-test.record beside
# this script. Exits 0 when that matches the record in the last commit and 1, after the diff,
# when not. Commit the record to accept a change in behavior, or `git checkout` it to drop the
# new one. Exits 2 when it can't run. The actions run in rex-test.lua, through `rex do`.
set -uo pipefail

here=${0:A:h}
config=${here:h}/rex/.config/rex
rex=${REX:-"/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"}

fail() {
  print -u2 "rex-test: $1"
  exit 2
}

[[ -x $rex ]] || fail "no rex CLI at $rex; set REX to its path"

# The root is resolved to its real path, the one git reports: macOS's temporary folder sits
# behind a symlink.
root=$(mktemp -d) && root=${root:A} || fail "can't make a temporary folder"
trap 'rm -rf $root' EXIT

# Repos made without your git config, so no hook, template, or signing key takes part.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

# commit DIR DAY: a commit in DIR dated that day of January 2026, named after its branch. The
# branch picker sorts by these dates.
commit() {
  local branch=$(git -C $1 branch --show-current)
  print $branch > $1/file && git -C $1 add file &&
    GIT_AUTHOR_DATE="2026-01-$2T12:00:00Z" GIT_COMMITTER_DATE="2026-01-$2T12:00:00Z" \
      git -C $1 commit -q -m "the $branch commit"
}

# repo DIR: a repo with one commit.
repo() {
  git init -q -b main $1 && commit $1 01
}

{
  # app is a clone with a branch of its own, one only on its remote, a linked worktree, and a
  # detached one. Once cloned, its origin is given a GitHub URL, which the GitHub actions read.
  # Beside it sit its data folder, an older repo, one with no commit yet, and one in a folder
  # the project picker skips.
  app=$root/roots/app
  repo $root/origin && git -C $root/origin checkout -q -b remote-only && commit $root/origin 04 &&
    git -C $root/origin checkout -q main && git clone -q $root/origin $app &&
    git -C $app checkout -q -b local-only && commit $app 02 && git -C $app checkout -q main &&
    git -C $app worktree add -q -b feature/x .worktrees/feature-x &&
    commit $app/.worktrees/feature-x 03 &&
    git -C $app worktree add -q --detach .worktrees/detached && mkdir $app/sub &&
    git -C $app remote set-url origin https://github.com/someone/app.git &&
    repo $root/roots/lib && repo $root/roots/archived/old && git init -q $root/roots/fresh &&
    mkdir -p $root/roots/data-siblings/app-data $root/elsewhere &&
    # The project picker sorts by the age of each index: 2 hours 10 minutes, and 73 hours.
    touch -A -021000 $root/roots/app/.git/index && touch -A -730000 $root/roots/lib/.git/index
} 2> $root/setup.log || fail "can't build the test repos: $(< $root/setup.log)"

REX_TEST_ROOT=$root REX_TEST_CONFIG=$config "$rex" do --timeout 120s $here/rex-test.lua ||
  fail "the test script stopped; see the error above"

cp $root/record $here/rex-test.record || fail "can't write $here/rex-test.record"
git -C $here diff --exit-code HEAD -- rex-test.record
