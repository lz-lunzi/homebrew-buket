#!/usr/bin/env python3
"""Batch-bump outdated Homebrew formulae and casks in this tap.

Replaces the per-file bash loop in ci.yml's "Bump formulae"/"Bump casks" steps:
one `brew livecheck --json` call returns every package's current/latest version,
so we avoid ~100 sequential livecheck invocations (each ~3-17s) and the
awk/sed text-parsing that broke on ANSI escapes.

Skips, in order:
  * files already marked `disable!` / `deprecate!` (retired)
  * multi-arch binary formulae (`on_macos do` / `on_linux do` blocks) — handled
    by update_multiarch.rb
  * Virtualenv formulae (resources must match the livecheck result)
  * casks whose `version` line is a `version:` hash (arm/intel/linux split);
    bump-cask-pr needs a single `--version`
  * packages with no livecheck result or already at latest
"""
import json
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
FORMULAE = REPO / "Formula"
CASKS = REPO / "Casks"

DISABLE_RE = re.compile(r"^\s*(deprecate!|disable!)\s", re.MULTILINE)
MULTIARCH_RE = re.compile(r"^\s*on_(?:macos|linux)\s+do\b", re.MULTILINE)
VIRTUALENV_RE = re.compile(r"^\s*Virtualenv\b", re.MULTILINE)
CASK_VERSION_RE = re.compile(r'^\s*version\s+(?:"[^"]+"|\d[\w.]*|\{.*\})\s*$', re.MULTILINE)


def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def current_version_json(name):
    """Stable version from `brew info --json=v2` (formulae only)."""
    r = sh(["brew", "info", "--json=v2", "--quiet", name])
    if r.returncode != 0:
        return None
    try:
        d = json.loads(r.stdout)
        return d["formulae"][0]["versions"]["stable"]
    except (ValueError, KeyError, IndexError):
        return None


def cask_current_version(path):
    m = CASK_VERSION_RE.search(path.read_text())
    if not m:
        return None
    v = m.group(0).strip()
    if v.startswith("version {"):
        return None  # hash form, skip
    return v.strip('"').strip()


def livecheck_all(kind, names):
    """One `brew livecheck --json` call for every candidate name in this tap.

    Names must be passed explicitly: with no positional args livecheck reads
    the watchlist (~/.homebrew/livecheck_watchlist.txt) instead of the tap.
    livecheck exits non-zero if ANY check fails but still prints JSON for the
    rest, so parse stdout regardless of return code.
    """
    cmd = ["brew", "livecheck", "--json", "--quiet", "--" + kind] + names
    r = sh(cmd, cwd=REPO)
    try:
        data = json.loads(r.stdout)
    except json.JSONDecodeError:
        print(f"livecheck ({kind}) failed rc={r.returncode}: {r.stderr.strip()[:300]}", file=sys.stderr)
        return {}
    out = {}
    for item in data:
        v = item.get("version") or {}
        latest = v.get("latest")
        if latest and not v.get("errored"):
            out[item.get("formula") or item.get("cask")] = latest
    return out


def bump(kind, paths, latest_map):
    changed = []
    for path in sorted(paths):
        name = path.stem
        latest = latest_map.get(name)
        if not latest:
            continue
        if kind == "formula":
            cur = current_version_json(name)
        else:
            cur = cask_current_version(path)
        if not cur or cur == latest:
            continue
        print(f"  {name}: {cur} -> {latest}")
        cmd = ["brew", f"bump-{'formula' if kind == 'formula' else 'cask'}-pr",
               name, "--version", latest, "--write-only", "--no-fork", "--no-audit"]
        r = sh(cmd)
        if r.returncode != 0:
            print(f"    FAILED: {r.stderr.strip() or r.stdout.strip()}", file=sys.stderr)
            continue
        changed.append(name)
    return changed

def candidates(kind):
    """Files eligible for generic bumping (retired/multiarch/virtualenv already filtered out)."""
    paths = sorted((FORMULAE if kind == "formula" else CASKS).glob("*.rb"))
    out = []
    for p in paths:
        text = p.read_text()
        if DISABLE_RE.search(text):
            continue
        if kind == "formula" and (MULTIARCH_RE.search(text) or VIRTUALENV_RE.search(text)):
            continue
        m = CASK_VERSION_RE.search(text) if kind == "cask" else None
        if m and m.group(0).lstrip().startswith("version {"):
            continue  # arm/intel/linux split hash; bump-cask-pr needs a single --version
        out.append(p)
    return out


def main():
    formula_paths = candidates("formula")
    cask_paths = candidates("cask")
    formula_latest = livecheck_all("formulae", [p.stem for p in formula_paths])
    cask_latest = livecheck_all("casks", [p.stem for p in cask_paths])

    print(f"==> {len(formula_paths)} formulae / {len(cask_paths)} casks eligible; "
          f"livecheck found {len(formula_latest)} / {len(cask_latest)} with a latest version")
    changed = bump("formula", formula_paths, formula_latest)
    changed += bump("cask", cask_paths, cask_latest)

    if changed:
        print(f"==> bumped {len(changed)}: {' '.join(changed)}")
    else:
        print("==> nothing to bump")
    return 0


if __name__ == "__main__":
    sys.exit(main())