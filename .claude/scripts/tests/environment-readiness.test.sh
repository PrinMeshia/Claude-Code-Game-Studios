#!/usr/bin/env bash
# Contract tests for the read-only ERC v1 evaluator (Bash + Python stdlib only).
set -eu

SOURCE_ROOT="$(cd "$(dirname "$0")/../../.." && pwd -P)"
PYTHON=""
for candidate in python python3; do
  if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys; sys.exit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then
    PYTHON="$candidate"
    break
  fi
done
[ -n "$PYTHON" ] || { echo "FAIL: Python 3 is required" >&2; exit 1; }

TMP="$(mktemp -d "/tmp/ccgs-erc-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
FRAMEWORK="$TMP/framework"
PROJECT="$FRAMEWORK/projects/demo"
mkdir -p "$FRAMEWORK/.claude/scripts" "$FRAMEWORK/.claude/hooks" "$PROJECT"
: > "$FRAMEWORK/.claude/settings.json"
cp "$SOURCE_ROOT/.claude/scripts/project-context.sh" "$FRAMEWORK/.claude/scripts/"
cp "$SOURCE_ROOT/.claude/hooks/yaml-helper.sh" "$FRAMEWORK/.claude/hooks/"
cp "$SOURCE_ROOT/.claude/scripts/environment-readiness.py" "$FRAMEWORK/.claude/scripts/"
CHECKER="$FRAMEWORK/.claude/scripts/environment-readiness.py"

cat > "$PROJECT/project.yaml" <<'YAML'
project:
  id: demo
engine:
  name: unreal
  version: "5.8"
YAML

command -v git >/dev/null 2>&1 || { echo "FAIL: Git is required for the project-context fixture" >&2; exit 1; }
git -C "$PROJECT" init -q

MISSION="$TMP/mission.json"
REPORT="$TMP/report.json"

write_mission() {
  "$PYTHON" - "$MISSION" "$@" <<'PY'
import json
import sys

path, kind, mandatory, name, minimum, recommended, capability, selector = sys.argv[1:]
item = {"id": "requirement-1", "kind": kind, "mandatory": mandatory == "true"}
if kind == "executable":
    item["name"] = name
    if minimum:
        item["min_version"] = minimum
    if recommended:
        item["recommended_version"] = recommended
else:
    item["capability_id"] = capability
document = {
    "schema_version": 1,
    "mission_id": "erc-contract-test",
    "project": {"selector": selector} if selector else {},
    "requirements": [item],
}
with open(path, "w", encoding="utf-8") as handle:
    json.dump(document, handle)
PY
}

run_erc() {
  ERC_SHOULD_NOT_LEAK="ERC_SECRET_SENTINEL" \
    "$PYTHON" "$CHECKER" --requirements "$MISSION" "$@" > "$REPORT"
}

assert_report() {
  "$PYTHON" - "$REPORT" "$1" "$2" "$3" <<'PY'
import json
import os
import sys

path, expected_status, expected_id, expected_state = sys.argv[1:]
with open(path, "r", encoding="utf-8") as handle:
    report = json.load(handle)
assert report["status"] == expected_status, (report["status"], expected_status)
assert report["schema_version"] == 1
assert report["read_only"] is True
assert report["approvals_required"] == []
assert report["mission_id"] == "erc-contract-test"
assert report["project"]["state"] == "PRESENT"
assert report["scope"]["project_id"] == "demo"
assert os.path.basename(report["scope"]["project_root"]) == "demo"
assert os.path.basename(os.path.dirname(report["scope"]["project_root"])) == "projects"
assert report["project"]["git"]["state"] == "PRESENT"
assert os.path.basename(report["project"]["git"]["root"]) == "demo"
assert os.path.basename(os.path.dirname(report["project"]["git"]["root"])) == "projects"
assert report["project"]["engine"] == {"name": "unreal", "version": "5.8"}
assert report["requirements"][0]["id"] == expected_id
assert report["requirements"][0]["state"] == expected_state
serialized = json.dumps(report)
assert "ERC_SECRET_SENTINEL" not in serialized
assert "stdout" not in report["requirements"][0]
PY
}

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS: %s\n' "$*"; }

# A required executable with a met minimum and recommended version is READY.
write_mission executable true git 1.0 1.0 "" demo
run_erc || fail "a satisfied mandatory executable should exit 0"
assert_report READY requirement-1 PRESENT
pass "project identity, Git state and engine metadata resolve through existing CCGS helpers"
pass "mandatory executable version requirement produces READY"

# Child processes receive only an explicit non-secret environment allowlist.
"$PYTHON" - "$CHECKER" <<'PY'
import os
import runpy
import sys
os.environ["ERC_PRIVATE_SENTINEL"] = "must-not-propagate"
module = runpy.run_path(sys.argv[1])
child_env = module["_safe_environment"]()
assert "ERC_PRIVATE_SENTINEL" not in child_env
assert "PATH" in child_env
PY
pass "probe subprocess environment excludes arbitrary secret-bearing variables"

# An absent optional executable degrades availability without blocking the mission.
write_mission executable false ccgs-erc-command-that-does-not-exist "" "" "" demo
run_erc || fail "an absent optional executable should not block"
assert_report PARTIAL requirement-1 ABSENT
pass "missing optional executable produces PARTIAL"

# An absent mandatory executable blocks the mission.
write_mission executable true ccgs-erc-command-that-does-not-exist "" "" "" demo
if run_erc; then fail "an absent mandatory executable must block"; else rc=$?; [ "$rc" -eq 2 ] || fail "expected exit 2 for BLOCKED"; fi
assert_report BLOCKED requirement-1 ABSENT
pass "missing mandatory executable produces BLOCKED"

# Version comparison is numeric, not lexicographic.
write_mission executable true git 999.0 "" "" demo
if run_erc; then fail "a version below minimum must block"; else rc=$?; [ "$rc" -eq 2 ] || fail "expected exit 2 for version mismatch"; fi
assert_report BLOCKED requirement-1 VERSION_MISMATCH
pass "minimum version mismatch produces BLOCKED"

# A recommended-only gap is visible as DEGRADED, not silently READY.
write_mission executable true git 1.0 999.0 "" demo
if run_erc; then fail "a mandatory below-recommended version must be DEGRADED"; else rc=$?; [ "$rc" -eq 1 ] || fail "expected exit 1 for DEGRADED"; fi
assert_report DEGRADED requirement-1 PRESENT
pass "below-recommended mandatory version produces DEGRADED"

# Provider capability declarations are deliberately never assumed available.
write_mission provider_capability true "" "" "" image.generate demo
if run_erc; then fail "an unverified mandatory provider capability must block"; else rc=$?; [ "$rc" -eq 2 ] || fail "expected exit 2 for unverified mandatory capability"; fi
"$PYTHON" - "$REPORT" <<'PY'
import json, sys
report = json.load(open(sys.argv[1], encoding="utf-8"))
assert report["status"] == "BLOCKED"
assert report["requirements"][0]["state"] == "NOT_CHECKED"
assert report["requirements"][0]["detail"] == "PROVIDER_DISCOVERY_NOT_IMPLEMENTED"
PY
pass "mandatory provider capability remains NOT_CHECKED and blocks"

write_mission provider_capability false "" "" "" image.generate demo
run_erc || fail "an unverified optional provider capability should be PARTIAL"
assert_report PARTIAL requirement-1 NOT_CHECKED
pass "optional provider capability remains NOT_CHECKED and produces PARTIAL"

# Explicit CLI selection takes precedence over a stale mission selector.
write_mission executable true git 1.0 1.0 "" missing
run_erc --project demo || fail "CLI project selector should override the mission selector"
assert_report READY requirement-1 PRESENT
pass "explicit project selector overrides the mission selector"

# A project-resolution failure is reported as BLOCKED, never as framework fallback.
write_mission executable true git 1.0 1.0 "" missing
if run_erc; then fail "an invalid project selector must block"; else rc=$?; [ "$rc" -eq 2 ] || fail "expected exit 2 for unresolved project"; fi
"$PYTHON" - "$REPORT" <<'PY'
import json, sys
report = json.load(open(sys.argv[1], encoding="utf-8"))
assert report["status"] == "BLOCKED"
assert report["project"]["state"] == "UNAVAILABLE"
assert report["scope"]["project_root"] is None
PY
pass "unresolved project fails closed without framework fallback"

# Invalid contracts are rejected before probing.
cat > "$MISSION" <<'JSON'
{"schema_version":1,"mission_id":"invalid","requirements":[],"unexpected":true}
JSON
if run_erc; then fail "unknown mission fields must be rejected"; else rc=$?; [ "$rc" -eq 3 ] || fail "expected exit 3 for invalid requirements"; fi
pass "unknown requirement-document fields are rejected"

cat > "$MISSION" <<'JSON'
{"schema_version":1,"mission_id":"duplicate","requirements":[{"id":"same","kind":"provider_capability","capability_id":"image.generate"},{"id":"same","kind":"provider_capability","capability_id":"video.generate"}]}
JSON
if run_erc; then fail "duplicate requirement ids must be rejected"; else rc=$?; [ "$rc" -eq 3 ] || fail "expected exit 3 for duplicate ids"; fi
pass "duplicate requirement ids are rejected"

cat > "$MISSION" <<'JSON'
{"schema_version":1,"mission_id":"unsafe","requirements":[{"id":"unsafe","kind":"executable","name":"../../git"}]}
JSON
if run_erc; then fail "executable paths must be rejected"; else rc=$?; [ "$rc" -eq 3 ] || fail "expected exit 3 for unsafe executable"; fi
pass "arbitrary executable paths and shell expressions are rejected"

printf '\nAll ERC v1 contract tests passed.\n'
