#!/bin/bash
# Keep the real home, tool configuration and team repos out of the test.
set -euo pipefail
unset CDPATH
tool=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd -P "$tmp"
export HOME=$PWD GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=$PWD/.gitconfig GIT_ALLOW_PROTOCOL=file
export XDG_CONFIG_HOME=$HOME/.config
mkdir -p tool team/shared/rules team/people/ana/rules extra/rules
cp -R "$tool/bin" "$tool/core" "$tool/scaffolding" tool/
git init -q team
mine=team/people/ana/agentfiles.txt
echo 'format v2' > team/shared/agentfiles.txt
printf 'format v2\n# off rule needs-you\n' > "$mine"
shared=shared/rules/replies.md
personal=people/ana/rules/replies.md
cat > "team/$shared" <<'MD'
# Replies

Start with the answer.
Wrap wherever it reads best.

- **choices**: Give your pick first.
  Explain what decided it.

Keep it short.
MD
echo '- **choices**: My own guidance.' > "team/$personal"
echo 'From a folder.' > extra/rules/replies.md
link=.claude/rules/agentfiles-shared-replies.md
sync_ok() { tool/bin/sync "$@" >log 2>&1 || { cat log; exit 1; }; }
reject() {
  if tool/bin/sync >log 2>&1 || ! grep -qF "$1" log; then cat log; echo "expected rejection: $1" >&2; exit 1; fi
}
check() {
  local out
  if [ "$1" = on ]; then
    [ "$(readlink "$link")" = "$HOME/team/$shared" ]
  else
    [ ! -L "$link" ]
  fi
  diff -u "team/$personal" .claude/rules/agentfiles-people-ana-replies.md
  diff -u tool/core/rules/agentfiles.md .claude/rules/agentfiles-core-agentfiles.md
  for out in .codex/AGENTS.md .config/opencode/AGENTS.md .cursor/plugins/local/agentfiles-rules/rules/agentfiles.mdc; do
    if [ "$1" = on ]; then
      grep -Fxq 'From `shared/rules/replies.md`' "$out"
      sed -n '/^# Replies$/,/^Keep it short\.$/p' "$out" > actual
      diff -u "team/$shared" actual
    elif grep -E 'shared/rules/replies|Start with|Wrap wherever|Give your pick|Explain what|Keep it short' "$out"; then
      echo "expected $shared to be off in $out" >&2; exit 1
    fi
    grep -Fxq 'From `people/ana/rules/replies.md`' "$out"
    grep -Fxq -f "team/$personal" "$out"
    grep -Fxq 'From `core/rules/agentfiles.md`' "$out"
  done
}
sync_ok --repo team --me ana
check on
echo 'off rule choices' >> "$mine"
reject 'Migrate to format v3'
check on
printf 'format v3\noff rule choices\n' > "$mine"
reject 'expected off rule <source>'
printf 'format v3\noff rule shared/rules/missing.md\n' > "$mine"
reject 'matches no rule file'
printf 'format v3\noff rule core/rules/agentfiles.md\n' > "$mine"
reject "the core can't be turned off"
printf 'format v3\nuse folder ~/extra\noff rule ~/extra/rules/replies.md\noff rule %s\n' "$shared" > "$mine"
sync_ok
check off
if grep -qF 'From a folder.' .codex/AGENTS.md; then exit 1; fi
echo 'format v3' > "$mine"
sync_ok
check on
echo 'ok: v2 compatibility, v3 file selection, source paths, core protection and re-enable in four outputs'
