#!/usr/bin/env bash
# Contract tests for yaml-helper project-root resolution.
set -eu

SOURCE_ROOT="$(cd "$(dirname "$0")/../../.." && pwd -P)"
HELPER="$SOURCE_ROOT/.claude/hooks/yaml-helper.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/ccgs-yaml-context-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }

mkdir -p "$TMP/framework/.claude/hooks" "$TMP/framework/docs" "$TMP/projects/covLab" "$TMP/projects/other"
cp "$HELPER" "$TMP/framework/.claude/hooks/yaml-helper.sh"

cat > "$TMP/framework/project.yaml" <<'YAML'
project:
  id: framework
engine:
  name: Godot
YAML

cat > "$TMP/projects/covLab/project.yaml" <<'YAML'
project:
  id: covLab
engine:
  name: Unreal
YAML

cat > "$TMP/projects/other/project.yaml" <<'YAML'
project:
  id: other
engine:
  name: Unity
YAML

OUT="$(cd "$TMP/framework/docs" && CCGS_PROJECT_ROOT="$TMP/projects/covLab" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" get_yaml_key project.yaml project.id)" || fail "explicit project root lookup should succeed"
[ "$OUT" = "covLab" ] || fail "expected covLab project id, got [$OUT]"
pass "direct YAML lookup uses CCGS_PROJECT_ROOT from a subdirectory"

OUT="$(cd "$TMP/framework" && CCGS_PROJECT_ROOT="$TMP/projects/covLab" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" get_yaml_key project.yaml engine.name)" || fail "engine lookup should succeed"
[ "$OUT" = "Unreal" ] || fail "expected Unreal from covLab, got [$OUT]"
pass "engine settings are read from the selected project"

OUT="$(cd "$TMP/framework" && CCGS_PROJECT_ROOT="$TMP/projects/other" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" get_yaml_key project.yaml engine.name)" || fail "second project lookup should succeed"
[ "$OUT" = "Unity" ] || fail "expected Unity from second project, got [$OUT]"
pass "different projects remain isolated"

OUT="$(cd "$TMP/framework" && bash "$TMP/framework/.claude/hooks/yaml-helper.sh" get_yaml_key project.yaml project.id)" || fail "legacy root lookup should succeed"
[ "$OUT" = "framework" ] || fail "legacy lookup changed, got [$OUT]"
pass "legacy root lookup remains unchanged when no explicit context is set"

if (cd "$TMP/framework" && CCGS_PROJECT_ROOT="$TMP/missing" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" get_yaml_key project.yaml project.id) >/dev/null 2>&1; then
  fail "invalid CCGS_PROJECT_ROOT must not fall back to framework config"
fi
pass "invalid CCGS_PROJECT_ROOT is rejected without fallback"

OUT="$(cd "$TMP/framework/docs" && CCGS_PROJECT_ROOT="$TMP/projects/covLab" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" resolve_config 2>&1)" || fail "resolve_config should preserve its hook-safe exit code"
printf '%s\n' "$OUT" | grep -F "engine: Unreal" >/dev/null || fail "resolve_config did not report the selected engine"
pass "resolve_config reports the selected project's engine"

OUT="$(cd "$TMP/framework/docs" && CCGS_PROJECT_ROOT="$TMP/missing" bash "$TMP/framework/.claude/hooks/yaml-helper.sh" resolve_config 2>&1)" || fail "invalid resolve_config context should preserve hook-safe exit code"
printf '%s\n' "$OUT" | grep -F "CCGS_PROJECT_ROOT is not an accessible directory" >/dev/null || fail "invalid resolve_config context was not reported"
if printf '%s\n' "$OUT" | grep -F "engine: Godot" >/dev/null; then
  fail "invalid project context fell back to the framework engine"
fi
pass "invalid resolve_config context fails closed without framework fallback"

printf '\nAll YAML project-context tests passed.\n'
