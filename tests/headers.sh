#!/bin/bash
# Check the linked skills in a disposable home, including the tool's own skill.
set -euo pipefail
unset CDPATH
tool=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd -P "$tmp"
export HOME=$PWD XDG_CONFIG_HOME=$PWD/.config
mkdir tool
cp -R "$tool/bin" "$tool/core" "$tool/scaffolding" tool/
git init -q team
mkdir -p team/shared/skills
printf 'format v3\noff skill disabled\n' > team/shared/agentfiles.txt

skill() {
  local dir=team/shared/skills/$1
  mkdir -p "$dir"
  printf '%s\n' --- "name: $1" "description: $2" --- 'description: Body: example' > "$dir/SKILL.md"
}
skill plain 'Report: a finding.'
skill trailing 'A finding:'
skill disabled 'Disabled: hidden.'
skill quoted ' "Report: a finding."'
skill single "'Report: a finding.'"
skill block $'>-\n  Report: a finding.'
skill safe 'https://example.org at 10:30 # Note: UTC'
skill flow '{text: hello}'
skill list '[one: two]'
skill literal $'|\n  Report: a finding.'
skill crlf 'Report: a finding.'
sed -i '' $'s/$/\r/' team/shared/skills/crlf/SKILL.md

tool/bin/sync --repo team >out 2>err
grep -q 'Synced' out
for name in plain trailing crlf; do
  test -L ".agents/skills/$name"
  grep -Fq "skills/$name/SKILL.md:3" err || { cat err; echo "missing warning for $name"; exit 1; }
done
test "$(grep -c 'warning:' err)" = 3 || { cat err; exit 1; }

skill plain '"Report: a finding."'
skill trailing 'A finding'
skill crlf 'A finding'
tool/bin/sync >out 2>err
if grep -F 'warning:' err; then exit 1; fi
echo 'ok: sync warns only for enabled skills with unquoted colon separators and still links them'
