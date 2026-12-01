#!/usr/bin/env python3
"""Mission-scoped, read-only CCGS Environment Readiness Check (ERC) v1.

Only executable basenames are accepted. Each executable probe is the fixed
argv [resolved_path, "--version"]; no shell, provider invocation or install is
performed. Raw process output is never included in the report.
"""
import argparse
import datetime
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import uuid


SCRIPT_DIR = os.path.dirname(os.path.realpath(__file__))
FRAMEWORK_ROOT = os.path.realpath(os.path.join(SCRIPT_DIR, "..", ".."))
CONTEXT_HELPER = os.path.join(FRAMEWORK_ROOT, ".claude", "scripts", "project-context.sh")
YAML_HELPER = os.path.join(FRAMEWORK_ROOT, ".claude", "hooks", "yaml-helper.sh")
PROCESS_TIMEOUT_SECONDS = 5
MAX_REQUIREMENTS_FILE_BYTES = 256 * 1024
MAX_REQUIREMENTS = 64
ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.:-]{0,63}$")
MISSION_ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$")
EXECUTABLE_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.+-]{0,127}$")
CAPABILITY_RE = re.compile(r"^[a-z][a-z0-9_.-]{0,63}$")
VERSION_RE = re.compile(r"^[0-9]+(?:\.[0-9]+){0,3}$")
DETECTED_VERSION_RE = re.compile(r"(?<![A-Za-z0-9])v?([0-9]+(?:\.[0-9]+){0,3})(?![A-Za-z0-9])")
PACKAGE_MANAGERS = (
    "brew", "dnf", "apt-get", "apt", "winget", "choco", "zypper",
    "pacman", "apk", "nix",
)
SAFE_ENVIRONMENT_KEYS = (
    "PATH", "PATHEXT", "HOME", "USERPROFILE", "APPDATA", "LOCALAPPDATA",
    "SYSTEMROOT", "WINDIR", "COMSPEC", "SHELL", "TMPDIR", "TMP", "TEMP",
    "LANG", "LC_ALL", "LC_CTYPE", "TERM", "MSYSTEM", "MSYSTEM_PREFIX",
    "MSYS2_PATH_TYPE", "CCGS_PROJECT_ROOT",
)


class RequirementsError(ValueError):
    pass


def _unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise RequirementsError("duplicate JSON object key")
        result[key] = value
    return result


def _require_keys(value, allowed, required, label):
    if not isinstance(value, dict):
        raise RequirementsError("{} must be an object".format(label))
    unknown = sorted(set(value) - set(allowed))
    missing = sorted(set(required) - set(value))
    if unknown:
        raise RequirementsError("{} contains unknown fields".format(label))
    if missing:
        raise RequirementsError("{} is missing required fields".format(label))


def _validate_version(value, label):
    if not isinstance(value, str) or not VERSION_RE.fullmatch(value):
        raise RequirementsError("{} must be a numeric version with 1-4 components".format(label))


def _version_tuple(value):
    parts = [int(part) for part in value.split(".")]
    return tuple(parts + [0] * (4 - len(parts)))


def load_requirements(path):
    try:
        if os.path.getsize(path) > MAX_REQUIREMENTS_FILE_BYTES:
            raise RequirementsError("requirements file exceeds size limit")
        with open(path, "r", encoding="utf-8") as handle:
            document = json.load(handle, object_pairs_hook=_unique_object)
    except RequirementsError:
        raise
    except (OSError, UnicodeError, json.JSONDecodeError):
        raise RequirementsError("cannot read a valid UTF-8 JSON requirements file")

    _require_keys(
        document,
        {"schema_version", "mission_id", "project", "requirements"},
        {"schema_version", "mission_id", "requirements"},
        "requirements document",
    )
    if type(document["schema_version"]) is not int or document["schema_version"] != 1:
        raise RequirementsError("schema_version must equal 1")
    mission_id = document["mission_id"]
    if not isinstance(mission_id, str) or not MISSION_ID_RE.fullmatch(mission_id):
        raise RequirementsError("mission_id has an invalid format")

    project = document.get("project", {})
    _require_keys(project, {"selector"}, set(), "project")
    if "selector" in project:
        selector = project["selector"]
        if not isinstance(selector, str) or not selector.strip():
            raise RequirementsError("project.selector must be a non-empty string")

    requirements = document["requirements"]
    if not isinstance(requirements, list) or len(requirements) > MAX_REQUIREMENTS:
        raise RequirementsError("requirements must be an array of at most 64 items")

    seen_ids = set()
    normalized = []
    for index, item in enumerate(requirements):
        label = "requirements[{}]".format(index)
        if not isinstance(item, dict):
            raise RequirementsError("{} must be an object".format(label))
        requirement_id = item.get("id")
        if not isinstance(requirement_id, str) or not ID_RE.fullmatch(requirement_id):
            raise RequirementsError("{} has an invalid id".format(label))
        if requirement_id in seen_ids:
            raise RequirementsError("requirement ids must be unique")
        seen_ids.add(requirement_id)

        kind = item.get("kind")
        if kind == "executable":
            _require_keys(
                item,
                {"id", "kind", "mandatory", "name", "min_version", "recommended_version"},
                {"id", "kind", "name"},
                label,
            )
            name = item["name"]
            if not isinstance(name, str) or not EXECUTABLE_RE.fullmatch(name):
                raise RequirementsError("{} name must be an executable basename".format(label))
            minimum = item.get("min_version")
            recommended = item.get("recommended_version")
            if minimum is not None:
                _validate_version(minimum, label + ".min_version")
            if recommended is not None:
                _validate_version(recommended, label + ".recommended_version")
            if minimum and recommended and _version_tuple(recommended) < _version_tuple(minimum):
                raise RequirementsError("{} recommended_version is lower than min_version".format(label))
        elif kind == "provider_capability":
            _require_keys(
                item,
                {"id", "kind", "mandatory", "capability_id"},
                {"id", "kind", "capability_id"},
                label,
            )
            capability_id = item["capability_id"]
            if not isinstance(capability_id, str) or not CAPABILITY_RE.fullmatch(capability_id):
                raise RequirementsError("{} capability_id has an invalid format".format(label))
        else:
            raise RequirementsError("{} kind is not supported by ERC v1".format(label))

        mandatory = item.get("mandatory", True)
        if type(mandatory) is not bool:
            raise RequirementsError("{} mandatory must be a boolean".format(label))
        normalized.append(dict(item, mandatory=mandatory))

    return {
        "mission_id": mission_id,
        "project_selector": project.get("selector"),
        "requirements": normalized,
    }


def _safe_environment(overrides=None):
    """Pass only non-secret runtime context to child probes and shared helpers."""
    safe = {
        key: os.environ[key]
        for key in SAFE_ENVIRONMENT_KEYS
        if key in os.environ
    }
    if overrides:
        safe.update(overrides)
    return safe


def _run_read_only(argv, env=None, timeout=PROCESS_TIMEOUT_SECONDS):
    try:
        return subprocess.run(
            argv,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
            check=False,
            env=_safe_environment(env),
        )
    except (OSError, subprocess.SubprocessError, ValueError):
        return None


def _read_os_release():
    name = ""
    version = ""
    try:
        if hasattr(platform, "freedesktop_os_release"):
            data = platform.freedesktop_os_release()
            name = data.get("PRETTY_NAME") or data.get("NAME", "")
            version = data.get("VERSION_ID", "")
        elif os.path.isfile("/etc/os-release"):
            values = {}
            with open("/etc/os-release", "r", encoding="utf-8", errors="replace") as handle:
                for line in handle:
                    key, separator, value = line.partition("=")
                    if separator and key in ("NAME", "PRETTY_NAME", "VERSION_ID"):
                        values[key] = value.strip().strip('"').strip("'")
            name = values.get("PRETTY_NAME") or values.get("NAME", "")
            version = values.get("VERSION_ID", "")
    except (OSError, AttributeError):
        pass
    return {"name": name or None, "version": version or None}


def collect_host():
    system = platform.system() or "Unknown"
    shell_value = os.environ.get("SHELL")
    if not shell_value and os.environ.get("BASH_VERSION"):
        shell_value = "bash"
    if not shell_value and system == "Windows":
        shell_value = "powershell" if os.environ.get("PSModulePath") else os.environ.get("COMSPEC")
    shell = os.path.basename(shell_value) if shell_value else None
    distribution = _read_os_release() if system == "Linux" else {"name": None, "version": None}
    package_managers = [name for name in PACKAGE_MANAGERS if shutil.which(name)]
    return {
        "os": system,
        "os_release": platform.release() or None,
        "distribution": distribution,
        "architecture": platform.machine() or None,
        "shell": shell,
        "package_managers_detected": package_managers,
        "python_version": platform.python_version(),
    }


def _native_path(path):
    """Convert a Git-Bash/MSYS path to a native path for Python/Git on Windows."""
    cygpath = shutil.which("cygpath")
    if cygpath:
        converted = _run_read_only([cygpath, "-aw", path])
        if converted is not None and converted.returncode == 0 and converted.stdout.strip():
            return os.path.realpath(converted.stdout.strip())
    return os.path.realpath(path)


def _bash_path(path):
    """Convert a native path to a Git-Bash/MSYS path when cygpath is available."""
    cygpath = shutil.which("cygpath")
    if cygpath:
        converted = _run_read_only([cygpath, "-au", path])
        if converted is not None and converted.returncode == 0 and converted.stdout.strip():
            return converted.stdout.strip()
    return path


def _parse_context_output(output):
    values = {}
    for line in output.splitlines():
        key, separator, value = line.partition("=")
        if separator and key in ("framework_root", "project_root", "project_id"):
            values[key] = value
    if set(values) != {"framework_root", "project_root", "project_id"}:
        return None
    return values


def _yaml_value(bash, helper, project_root, key, env):
    result = _run_read_only(
        [bash, helper, "get_yaml_key", project_root.rstrip("/\\") + "/project.yaml", key],
        env=env,
    )
    if result is None or result.returncode != 0:
        return None
    value = result.stdout.strip()
    return value or None


def _resolve_bash():
    """Find Bash; on Windows, reject WSL Bash and require a Git-Bash/MSYS runtime."""
    if platform.system() != "Windows":
        return shutil.which("bash")
    candidates = []
    for directory in os.environ.get("PATH", "").split(os.pathsep):
        if not directory:
            continue
        for filename in ("bash.exe", "bash"):
            candidate = os.path.join(directory, filename)
            if os.path.isfile(candidate) and candidate not in candidates:
                candidates.append(candidate)
    for candidate in candidates:
        probe = _run_read_only([candidate, "-c", "uname -s"])
        if probe is not None and probe.returncode == 0:
            system_name = (probe.stdout or "").strip().upper()
            if system_name.startswith(("MINGW", "MSYS", "CYGWIN")):
                return candidate
    return None


def collect_project(selector):
    project = {
        "state": "UNAVAILABLE",
        "detail": "PROJECT_CONTEXT_UNRESOLVED",
        "project_root": None,
        "project_id": None,
        "git": {"state": "NOT_CHECKED"},
        "engine": {"name": None, "version": None},
    }
    bash = _resolve_bash()
    if not bash:
        project["detail"] = "GIT_BASH_NOT_FOUND" if platform.system() == "Windows" else "BASH_NOT_FOUND"
        return project
    if platform.system() == "Windows" and not shutil.which("cygpath"):
        project["detail"] = "CYGPATH_NOT_FOUND"
        return project
    if not os.path.isfile(CONTEXT_HELPER):
        project["detail"] = "CONTEXT_HELPER_MISSING"
        return project
    argv = [bash, _bash_path(CONTEXT_HELPER)]
    if selector:
        if platform.system() == "Windows" and re.match(r"^[A-Za-z]:[\\/]", selector):
            selector = _bash_path(selector)
        argv.append(selector)
    context = _run_read_only(argv)
    if context is None or context.returncode != 0:
        project["detail"] = "PROJECT_CONTEXT_UNRESOLVED"
        return project
    values = _parse_context_output(context.stdout)
    if values is None:
        project["detail"] = "PROJECT_CONTEXT_INVALID_OUTPUT"
        return project
    try:
        resolved_framework = _native_path(values["framework_root"])
        resolved_project = _native_path(values["project_root"])
        if not os.path.samefile(resolved_framework, FRAMEWORK_ROOT):
            project["detail"] = "FRAMEWORK_ROOT_MISMATCH"
            project["state"] = "INCOMPATIBLE"
            return project
    except (OSError, ValueError):
        project["detail"] = "PROJECT_CONTEXT_PATH_INVALID"
        return project

    project["project_root"] = resolved_project
    project["project_id"] = values["project_id"]
    project["detail"] = None

    git = shutil.which("git")
    if not git:
        project["git"] = {"state": "UNAVAILABLE", "detail": "GIT_NOT_FOUND"}
        project["state"] = "UNAVAILABLE"
        project["detail"] = "GIT_NOT_FOUND"
        return project

    git_root = _run_read_only([git, "-C", resolved_project, "rev-parse", "--show-toplevel"])
    if git_root is None or git_root.returncode != 0:
        project["git"] = {"state": "ABSENT", "detail": "GIT_REPOSITORY_NOT_FOUND"}
        project["state"] = "ABSENT"
        project["detail"] = "GIT_REPOSITORY_NOT_FOUND"
        return project
    git_root_path = _native_path(git_root.stdout.strip())
    try:
        is_project_root = os.path.samefile(git_root_path, resolved_project)
    except (OSError, ValueError):
        is_project_root = False
    if not is_project_root:
        project["git"] = {
            "state": "INCOMPATIBLE",
            "root": git_root_path,
            "detail": "PROJECT_NOT_GIT_ROOT",
        }
        project["state"] = "INCOMPATIBLE"
        project["detail"] = "PROJECT_NOT_GIT_ROOT"
        return project

    branch_result = _run_read_only([git, "-C", resolved_project, "rev-parse", "--abbrev-ref", "HEAD"])
    status_result = _run_read_only(
        [git, "-C", resolved_project, "status", "--porcelain", "--untracked-files=normal"]
    )
    commit_result = _run_read_only([git, "-C", resolved_project, "rev-parse", "HEAD"])
    if branch_result is None or branch_result.returncode != 0 or status_result is None or status_result.returncode != 0:
        project["git"] = {"state": "UNAVAILABLE", "root": git_root_path, "detail": "GIT_STATUS_UNAVAILABLE"}
        project["state"] = "UNAVAILABLE"
        project["detail"] = "GIT_STATUS_UNAVAILABLE"
        return project

    project["git"] = {
        "state": "PRESENT",
        "root": git_root_path,
        "branch": branch_result.stdout.strip() or None,
        "commit": commit_result.stdout.strip() if commit_result and commit_result.returncode == 0 else None,
        "worktree_clean": not bool(status_result.stdout.strip()),
        "changed_entries": len(status_result.stdout.splitlines()),
    }

    if os.path.isfile(YAML_HELPER):
        # Keep the original Bash-visible paths in the environment. Git Bash
        # and native Python use different path syntaxes on Windows. Do not
        # forward arbitrary user environment variables to the shared helper.
        helper_env = _safe_environment({
            "CCGS_FRAMEWORK_ROOT": values["framework_root"],
            "CCGS_PROJECT_ROOT": values["project_root"],
            "CCGS_PROJECT_ID": values["project_id"],
        })
        project_yaml_root = values["project_root"]
        project["engine"] = {
            "name": _yaml_value(bash, _bash_path(YAML_HELPER), project_yaml_root, "engine.name", helper_env),
            "version": _yaml_value(bash, _bash_path(YAML_HELPER), project_yaml_root, "engine.version", helper_env),
        }
    project["state"] = "PRESENT"
    return project


def probe_executable(requirement):
    name = requirement["name"]
    path = shutil.which(name)
    result = {
        "id": requirement["id"],
        "kind": "executable",
        "mandatory": requirement["mandatory"],
        "state": "ABSENT",
        "name": name,
        "path": None,
        "probe_args": ["--version"],
        "version": None,
        "min_version": requirement.get("min_version"),
        "recommended_version": requirement.get("recommended_version"),
        "minimum_version_met": None,
        "recommended_version_met": None,
        "detail": "EXECUTABLE_NOT_FOUND",
    }
    if not path:
        return result

    result["path"] = os.path.realpath(path)
    process = _run_read_only([result["path"], "--version"])
    if process is None:
        result["state"] = "UNAVAILABLE"
        result["detail"] = "VERSION_PROBE_FAILED"
        return result
    if process.returncode != 0:
        result["state"] = "UNAVAILABLE"
        result["detail"] = "VERSION_PROBE_FAILED"
        return result

    # Never return or log raw stdout/stderr: executables are not trusted to keep
    # their version output free of environment-specific or secret-bearing data.
    match = DETECTED_VERSION_RE.search((process.stdout or "") + "\n" + (process.stderr or ""))
    if not match:
        result["state"] = "UNAVAILABLE"
        result["detail"] = "VERSION_NOT_DETECTED"
        return result

    version = match.group(1)
    result["version"] = version
    actual = _version_tuple(version)
    minimum = requirement.get("min_version")
    recommended = requirement.get("recommended_version")
    result["minimum_version_met"] = minimum is None or actual >= _version_tuple(minimum)
    result["recommended_version_met"] = recommended is None or actual >= _version_tuple(recommended)

    if not result["minimum_version_met"]:
        result["state"] = "VERSION_MISMATCH"
        result["detail"] = "BELOW_MINIMUM_VERSION"
    else:
        result["state"] = "PRESENT"
        result["detail"] = (
            "BELOW_RECOMMENDED_VERSION"
            if not result["recommended_version_met"]
            else "VERSION_VERIFIED"
        )
    return result


def probe_requirement(requirement):
    if requirement["kind"] == "executable":
        return probe_executable(requirement)
    return {
        "id": requirement["id"],
        "kind": "provider_capability",
        "mandatory": requirement["mandatory"],
        "state": "NOT_CHECKED",
        "capability_id": requirement["capability_id"],
        "detail": "PROVIDER_DISCOVERY_NOT_IMPLEMENTED",
    }


def evaluate(project, requirements):
    if project["state"] != "PRESENT":
        return "BLOCKED"
    for requirement in requirements:
        if requirement["mandatory"] and requirement["state"] != "PRESENT":
            return "BLOCKED"
    for requirement in requirements:
        if requirement["mandatory"] and requirement.get("recommended_version_met") is False:
            return "DEGRADED"
    for requirement in requirements:
        if not requirement["mandatory"]:
            if requirement["state"] != "PRESENT" or requirement.get("recommended_version_met") is False:
                return "PARTIAL"
    return "READY"


def utc_now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Run a mission-scoped, read-only CCGS Environment Readiness Check."
    )
    parser.add_argument("--requirements", required=True, help="Path to a JSON v1 mission requirements file.")
    parser.add_argument("--project", help="Explicit project id/path; overrides project.selector in the requirements.")
    args = parser.parse_args(argv)

    try:
        mission = load_requirements(args.requirements)
    except RequirementsError as error:
        print("environment-readiness: invalid requirements: {}".format(error), file=sys.stderr)
        return 3

    selector = args.project or mission["project_selector"]
    project = collect_project(selector)
    observations = [probe_requirement(item) for item in mission["requirements"]]
    report = {
        "schema_version": 1,
        "check_id": uuid.uuid4().hex,
        "checked_at": utc_now(),
        "mission_id": mission["mission_id"],
        "status": evaluate(project, observations),
        "scope": {
            "framework_root": FRAMEWORK_ROOT,
            "project_selector": selector,
            "project_root": project["project_root"],
            "project_id": project["project_id"],
        },
        "host": collect_host(),
        "project": project,
        "requirements": observations,
        "approvals_required": [],
        "read_only": True,
    }
    json.dump(report, sys.stdout, ensure_ascii=False, indent=2, sort_keys=True)
    sys.stdout.write("\n")
    if report["status"] == "BLOCKED":
        return 2
    if report["status"] == "DEGRADED":
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
