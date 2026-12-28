#!/bin/bash
# Exercise real sync, including git fetch, entirely inside a disposable home.
set -euo pipefail
unset CDPATH
tool=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd -P "$tmp"
export HOME=$PWD GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=$PWD/.gitconfig GIT_ALLOW_PROTOCOL=file
export XDG_CONFIG_HOME=$HOME/.config
mkdir tool
cp -R "$tool/bin" "$tool/core" "$tool/scaffolding" tool/
git init -q -b main source
git config --file "$GIT_CONFIG_GLOBAL" url."file://$HOME/source".insteadOf https://example.org/source
git init -q team
mkdir -p team/shared team/people/ana/skills/personal team/people/bob
echo 'format v2' > team/people/bob/agentfiles.txt
echo 'format v2' > team/shared/agentfiles.txt
mine=team/people/ana/agentfiles.txt
echo 'format v2' > "$mine"
echo 'follow git https://example.org/source/tree/main/skills' >> "$mine"
touch team/people/ana/skills/personal/SKILL.md
for name in one two; do
  mkdir -p "source/skills/$name" "local work/$name"
  echo followed > "source/skills/$name/SKILL.md"
  echo working > "local work/$name/SKILL.md"
done
mkdir -p 'local work/one/init'
echo 'exit 1' > 'local work/one/init/unwanted.sh'
git -C source add .
git -C source -c user.name=Tester -c user.email=test@example.org commit -qm skills
git -C source tag v1

sync_ok() { tool/bin/sync "$@" >log 2>&1 || { cat log; exit 1; }; }
reject() {
  local error=$1; shift
  if tool/bin/sync "$@" >log 2>&1 || ! grep -qF "$error" log; then cat log; echo "expected rejection: $error" >&2; exit 1; fi
}
check() {
  local d
  for d in .agents .claude; do
    [ "$(cat "$d/skills/$1/SKILL.md")" = "$2" ] || { echo "expected $2 in $d/skills/$1" >&2; exit 1; }
  done
}

sync_ok --repo team --me ana
check one followed
mkdir -p team/shared/skills/one
touch team/shared/skills/one/SKILL.md
reject 'two skills named one' --draft 'local work/one'
rm -r team/shared/skills/one
sync_ok --draft 'local work/one'
grep -F 'draft one -> ~/local work/one' log
check one working
check two followed
echo edited > 'local work/one/SKILL.md'
check one edited
# A second machine reads the very same team repo without the draft.
mkdir -p other/tool
cp -R tool/bin tool/core tool/scaffolding other/tool/
(cd other && HOME=$PWD sync_ok --repo ../team --me ana && check one followed)
check one edited
ln -s "$HOME/local work/two" one
reject 'expected a checkout of one' --draft one
sync_ok --draft 'local work/two'
sync_ok
check one edited
check two working
reject 'expected a skill folder' --draft missing
reject 'expected an enabled git skill' --draft tool/core/skills/agentfiles
reject 'expected an enabled git skill' --draft team/people/ana/skills/personal
reject 'expected an active draft' --end-draft absent
reject 'expected your checkout' --draft .cache/agentfiles/follow/example.org/source@main/skills/one
echo updated > source/skills/one/SKILL.md
git -C source -c user.name=Tester -c user.email=test@example.org commit -qam update
sync_ok
check one edited
sync_ok --end-draft one
check one updated
check two working

# A missing checkout returns to git. Restoring it cannot silently re-enable a draft.
mv 'local work/two' elsewhere
sync_ok
grep -F 'Ending draft two: missing' log
mv elsewhere 'local work/two'
sync_ok
check two followed

# A changed source, off or a different identity ends the draft.
sync_ok --draft 'local work/one'
echo 'format v2' > "$mine"
echo 'use git https://example.org/source/tree/v1/skills' >> "$mine"
sync_ok
grep -F 'Ending draft one:' log
check one followed
sync_ok --draft 'local work/one'
echo 'off skill one' >> "$mine"
sync_ok
[ ! -L .agents/skills/one ] && [ ! -L .claude/skills/one ] || exit 1
reject 'expected an enabled git skill' --draft 'local work/one'
grep -v '^off ' "$mine" > team/shared/agentfiles.txt
echo 'format v2' > "$mine"
sync_ok
check one followed
sync_ok --draft 'local work/one'
check one edited
sync_ok --me bob
check one followed
cp -R team another-team
sync_ok --draft 'local work/one'
sync_ok --repo another-team
check one followed

# Refuse to take over a redirected link, even when ending a draft.
sync_ok --draft 'local work/one'
ln -sfn "$HOME/local work/two" .agents/skills/one
reject 'Changed nothing' --end-draft one
[ "$(readlink .agents/skills/one)" = "$HOME/local work/two" ]
grep -q '^draft ' tool/.local
ln -sfn "$HOME/local work/one" .agents/skills/one
sync_ok --end-draft one
check one followed
echo 'ok: git skills, live edits, isolation, fallback and rollback'
