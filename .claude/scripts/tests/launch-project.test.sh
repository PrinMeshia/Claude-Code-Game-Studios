#!/usr/bin/env bash
# Contract tests for launch-project.sh. Uses a fake claude executable; no API call.
set -eu

SOURCE_ROOT="$(cd "$(dirname "$0")/../../.." && pwd -P)"
if [ -z "${CCGS_LAUNCH_TEST_AUTOCRLF:-}" ]; then
  for setting in true false; do
    printf '\n=== Launcher contract: core.autocrlf=%s ===\n' "$setting"
    CCGS_LAUNCH_TEST_AUTOCRLF="$setting" bash "$SOURCE_ROOT/.claude/scripts/tests/launch-project.test.sh" || exit $?
  done
  exit 0
fi

TEST_PYTHON=""
for candidate in python python3 py; do
  if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys; sys.exit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then
    TEST_PYTHON="$candidate"
    break
  fi
done
[ -n "$TEST_PYTHON" ] || { echo "FAIL: Python 3 is required by the launcher test." >&2; exit 1; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/ccgs-launch-test.XXXXXX")"
cleanup() {
  local preserve_tmp=0
  if [ -n "${JUNCTION_PROJECT:-}" ] && command -v cmd.exe >/dev/null 2>&1 && command -v cygpath >/dev/null 2>&1; then
    for label in hooks scripts; do
      target="$JUNCTION_PROJECT/.claude/$label"
      if [ -d "$target" ]; then
        target_win="$(cygpath -aw "$target" 2>/dev/null || true)"
        if [ -n "$target_win" ]; then cmd.exe //c rmdir "$target_win" >/dev/null 2>&1 || true; fi
      fi
      [ ! -d "$target" ] || preserve_tmp=1
    done
  fi
  if [ "$preserve_tmp" -eq 0 ]; then
    rm -rf "$TMP"
  else
    echo "WARNING: a Windows junction remains; preserving test directory to avoid traversing it: $TMP" >&2
  fi
}
trap cleanup EXIT HUP INT TERM

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }

FRAMEWORK="$TMP/framework"
mkdir -p "$FRAMEWORK/.claude/scripts" "$FRAMEWORK/.claude/hooks" "$FRAMEWORK/.claude/agents" "$FRAMEWORK/projects/covLab" "$FRAMEWORK/projects/occupied" "$TMP/bin"
: > "$FRAMEWORK/.claude/settings.json"
cat > "$FRAMEWORK/.claude/settings.json" <<'JSON'
{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"echo test"}]}]},"permissions":{"defaultMode":"default","deny":["Bash(rm -rf *)"]}}
JSON
: > "$FRAMEWORK/project.yaml"
cat > "$FRAMEWORK/projects/covLab/project.yaml" <<'YAML'
project:
  id: covLab
YAML
cat > "$FRAMEWORK/projects/occupied/project.yaml" <<'YAML'
project:
  id: occupied
YAML
git -C "$FRAMEWORK" init -q
git -C "$FRAMEWORK" config core.autocrlf "$CCGS_LAUNCH_TEST_AUTOCRLF"
git -C "$FRAMEWORK/projects/covLab" init -q
git -C "$FRAMEWORK/projects/occupied" init -q
cp "$SOURCE_ROOT/.claude/scripts/project-context.sh" "$FRAMEWORK/.claude/scripts/project-context.sh"
cp "$SOURCE_ROOT/.claude/scripts/launch-project.sh" "$FRAMEWORK/.claude/scripts/launch-project.sh"
printf '# shared hook fixture\n' > "$FRAMEWORK/.claude/hooks/shared-hook.sh"
mkdir -p "$FRAMEWORK/projects/covLab/.claude"
cp -a "$FRAMEWORK/.claude/hooks" "$FRAMEWORK/projects/covLab/.claude/hooks"
cp -a "$FRAMEWORK/.claude/scripts" "$FRAMEWORK/projects/covLab/.claude/scripts"

# Simulate a CRLF working-tree copy from a Windows checkout. The tracked
# framework snapshot remains LF, so comparison must ignore only CRLF encoding.
"$TEST_PYTHON" - "$FRAMEWORK/projects/covLab/.claude/scripts" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
for path in root.rglob("*"):
    if not path.is_file():
        continue
    data = path.read_bytes()
    if b"\0" in data:
        continue
    path.write_bytes(data.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n"))
PY

# Simulate a project that copied the runtime before the framework's latest
# launcher update. The historical copy must still be safely adoptable.
git -C "$FRAMEWORK" config user.name "CCGS Tests"
git -C "$FRAMEWORK" config user.email "ccgs-tests@example.invalid"
git -C "$FRAMEWORK" add .claude project.yaml
git -C "$FRAMEWORK" commit -qm "test fixture: baseline shared runtime"
printf '\n# simulated later framework update\n' >> "$FRAMEWORK/.claude/scripts/launch-project.sh"

cat > "$TMP/bin/claude" <<'CLAUDE'
#!/usr/bin/env bash
{
  printf 'cwd=%s\n' "$PWD"
  printf 'framework=%s\n' "${CCGS_FRAMEWORK_ROOT:-}"
  printf 'project=%s\n' "${CCGS_PROJECT_ROOT:-}"
  printf 'id=%s\n' "${CCGS_PROJECT_ID:-}"
  printf 'gateguard=%s\n' "${GATEGUARD_EXEMPT_GLOBS:-}"
  previous=""
  for arg in "$@"; do
    printf 'arg=%s\n' "$arg"
    if [ "$previous" = settings ]; then
      printf 'settings-begin\n'
      cat "$arg"
      printf '\nsettings-end\n'
      previous=""
    elif [ "$arg" = "--settings" ]; then
      previous=settings
    fi
  done
} > "$CCGS_TEST_LOG"
CLAUDE
chmod +x "$TMP/bin/claude"

export PATH="$TMP/bin:$PATH"
export CCGS_TEST_LOG="$TMP/claude.log"
export GATEGUARD_EXEMPT_GLOBS="existing/scratch/**"

(
  cd "$FRAMEWORK"
  bash .claude/scripts/launch-project.sh covLab
) || fail "launcher should start selected project"
EXPECTED_PROJECT="$(cd -P "$FRAMEWORK/projects/covLab" && pwd -P)"
EXPECTED_FRAMEWORK="$(cd -P "$FRAMEWORK" && pwd -P)"
if ! grep -F "cwd=$EXPECTED_PROJECT" "$CCGS_TEST_LOG" >/dev/null; then echo "Expected cwd: [$EXPECTED_PROJECT]" >&2; cat "$CCGS_TEST_LOG" >&2; fail "Claude cwd is not selected project"; fi
grep -F "project=$EXPECTED_PROJECT" "$CCGS_TEST_LOG" >/dev/null || fail "project context was not exported"
grep -F 'gateguard=existing/scratch/**,**/documentation/**/*.md,**/docs/**/*.md' "$CCGS_TEST_LOG" >/dev/null || fail "GateGuard documentation exemptions were not appended while preserving operator globs"
grep -F "framework=$EXPECTED_FRAMEWORK" "$CCGS_TEST_LOG" >/dev/null || fail "framework context was not exported"
grep -F "arg=--add-dir" "$CCGS_TEST_LOG" >/dev/null || fail "framework was not added as a resource directory"
grep -F '"hooks"' "$CCGS_TEST_LOG" >/dev/null || fail "session hook settings were not passed"
grep -F '"deny"' "$CCGS_TEST_LOG" >/dev/null || fail "framework permission deny rules were not passed"
if grep -F '"defaultMode"' "$CCGS_TEST_LOG" >/dev/null; then fail "framework default permission mode must not override project settings"; fi
[ -d "$FRAMEWORK/projects/covLab/.claude/hooks" ] || fail "project hooks link is missing"
[ -d "$FRAMEWORK/projects/covLab/.claude/scripts" ] || fail "project scripts link is missing"
if command -v cmd.exe >/dev/null 2>&1 && command -v cygpath >/dev/null 2>&1; then
  for label in hooks scripts; do
    target_win="$(cygpath -aw "$FRAMEWORK/projects/covLab/.claude/$label")"
    source_win="$(cygpath -aw "$FRAMEWORK/.claude/$label")"
    if ! "$TEST_PYTHON" - "$target_win" "$source_win" <<'PY'
import os
import sys
left, right = sys.argv[1:3]
try:
    same = os.path.samefile(left, right)
except (OSError, ValueError):
    same = False
if not same:
    same = os.path.normcase(os.path.realpath(os.path.abspath(left))) == os.path.normcase(os.path.realpath(os.path.abspath(right)))
raise SystemExit(0 if same else 1)
PY
    then
      fail "Windows runtime $label path does not resolve to the shared framework directory"
    fi
  done
  pass "Windows shared runtime paths resolve to their framework directories"
fi
git -C "$FRAMEWORK/projects/covLab" check-ignore -q .claude/hooks || fail "hooks link is not ignored by local Git excludes"
git -C "$FRAMEWORK/projects/covLab" check-ignore -q .claude/scripts || fail "scripts link is not ignored by local Git excludes"
STATUS="$(git -C "$FRAMEWORK/projects/covLab" status --short)"
if printf '%s\n' "$STATUS" | grep -F '?? .claude/' >/dev/null; then
  printf 'Unexpected project .claude status:\n%s\n' "$STATUS" >&2
  fail "generated runtime links must not appear as untracked files"
fi
pass "selected project is the primary working directory and shared runtime is linked"
BACKUP_DIR="$(git -C "$FRAMEWORK/projects/covLab" rev-parse --absolute-git-dir)/ccgs-runtime-backups"
[ -d "$BACKUP_DIR" ] || fail "exact duplicate backups were not preserved in Git metadata"
[ -f "$BACKUP_DIR"/hooks-*/shared-hook.sh ] || fail "original hooks copy was not backed up"
[ -f "$BACKUP_DIR"/scripts-*/launch-project.sh ] || fail "original scripts copy was not backed up"
pass "historical CRLF project copies are adopted with recoverable backups"

# A second and third launch must reuse the installed links without creating
# additional backups or duplicate Git excludes.
BACKUP_COUNT_BEFORE="$(find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d '[:space:]')"
EXCLUDE_FILE="$BACKUP_DIR/../info/exclude"
HOOK_EXCLUDE_COUNT_BEFORE="$(grep -F -x -c '/.claude/hooks' "$EXCLUDE_FILE" || true)"
SCRIPT_EXCLUDE_COUNT_BEFORE="$(grep -F -x -c '/.claude/scripts' "$EXCLUDE_FILE" || true)"
for iteration in 2 3; do
  (
    cd "$FRAMEWORK"
    bash .claude/scripts/launch-project.sh covLab
  ) || fail "launcher run $iteration should remain successful"
done
BACKUP_COUNT_AFTER="$(find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d '[:space:]')"
[ "$BACKUP_COUNT_AFTER" = "$BACKUP_COUNT_BEFORE" ] || fail "repeated launches created additional backups"
[ "$(grep -F -x -c '/.claude/hooks' "$EXCLUDE_FILE" || true)" = "$HOOK_EXCLUDE_COUNT_BEFORE" ] || fail "hooks exclude was duplicated"
[ "$(grep -F -x -c '/.claude/scripts' "$EXCLUDE_FILE" || true)" = "$SCRIPT_EXCLUDE_COUNT_BEFORE" ] || fail "scripts exclude was duplicated"
pass "three consecutive launches are idempotent"

if (
  cd "$FRAMEWORK"
  bash .claude/scripts/launch-project.sh covLab -- --worktree
) >/dev/null 2>&1; then
  fail "explicit worktree option must be rejected"
fi
pass "worktree CLI option rejected"

mkdir -p "$FRAMEWORK/projects/occupied/.claude/hooks"
printf 'keep\n' > "$FRAMEWORK/projects/occupied/.claude/hooks/custom.sh"
if (
  cd "$FRAMEWORK"
  bash .claude/scripts/launch-project.sh occupied
) >/dev/null 2>&1; then
  fail "project-owned hooks directory must not be replaced"
fi
grep -F "keep" "$FRAMEWORK/projects/occupied/.claude/hooks/custom.sh" >/dev/null || fail "existing project hook was modified"
pass "existing project hook directory is preserved and launch fails closed"

cat > "$FRAMEWORK/.claude/agents/worktree-agent.md" <<'AGENT'
---
name: worktree-agent
isolation: worktree
---
AGENT
if (
  cd "$FRAMEWORK"
  bash .claude/scripts/launch-project.sh covLab
) >/dev/null 2>&1; then
  fail "worktree-isolated agent must block direct-mode launch"
fi
rm -f "$FRAMEWORK/.claude/agents/worktree-agent.md"
pass "worktree-isolated agent frontmatter blocks launch"

(
  cd "$FRAMEWORK"
  bash .claude/scripts/launch-project.sh
) || fail "legacy root launch should remain available"
grep -F "cwd=$EXPECTED_FRAMEWORK" "$CCGS_TEST_LOG" >/dev/null || fail "legacy mode did not keep framework root as cwd"
pass "legacy single-project launch remains available"

# Exercise actual NTFS junction recognition on Windows independently of
# whether Git Bash is allowed to create symbolic links.
if command -v cmd.exe >/dev/null 2>&1 && command -v cygpath >/dev/null 2>&1; then
  JUNCTION_PROJECT="$FRAMEWORK/projects/junction"
  mkdir -p "$JUNCTION_PROJECT/.claude"
  cat > "$JUNCTION_PROJECT/project.yaml" <<'YAML'
project:
  id: junction
YAML
  git -C "$JUNCTION_PROJECT" init -q
  for label in hooks scripts; do
    target_win="$(cygpath -aw "$JUNCTION_PROJECT/.claude/$label")"
    source_win="$(cygpath -aw "$FRAMEWORK/.claude/$label")"
    if ! cmd.exe //c mklink //J "$target_win" "$source_win" >/dev/null 2>&1; then
      fail "could not create Windows junction fixture for $label"
    fi
  done
  (cd "$FRAMEWORK" && bash .claude/scripts/launch-project.sh junction) || fail "launcher should accept existing NTFS junctions"
  JUNCTION_GIT_DIR="$(git -C "$JUNCTION_PROJECT" rev-parse --absolute-git-dir)"
  [ ! -d "$JUNCTION_GIT_DIR/ccgs-runtime-backups" ] || fail "existing junctions were incorrectly backed up"
  (cd "$FRAMEWORK" && bash .claude/scripts/launch-project.sh junction) || fail "second launch through existing NTFS junctions should succeed"
  [ ! -d "$JUNCTION_GIT_DIR/ccgs-runtime-backups" ] || fail "repeated junction launch created backups"
  pass "existing NTFS junctions are recognized without adoption or backups"
else
  printf 'SKIP: NTFS junction fixture is Windows-only\n'
fi

printf '\nAll launcher contract tests passed (core.autocrlf=%s).\n' "$CCGS_LAUNCH_TEST_AUTOCRLF"