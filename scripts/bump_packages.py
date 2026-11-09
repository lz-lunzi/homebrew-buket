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

Casks with per-architecture sha256 (`on_arm` / `on_intel` blocks) cannot be
rewritten by `brew bump-cask-pr` (it expects one sha256). Those listed in
SHA256SUMS_CASKS are bumped from the upstream release's SHA256SUMS asset —
official checksums only, never computed by downloading the artifact (AGENTS
「校验值获取（禁止下载算哈希）」). Add an entry there when a split-arch cask
ships a sums file; unknown split-arch casks still go through the generic path
and report FAILED, which is the signal to add a config or a dedicated updater.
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

# Split-arch casks bumped from the upstream release's checksum asset.
#   repo        GitHub owner/repo (for the releases API)
#   tag_prefix  release tag prefix ("v0.9.3" -> "v")
#   sums_asset  asset name holding the sha256 lines
#   arch_files  cask block name -> filename template inside the sums file
SHA256SUMS_CASKS = {
    "flclash": {
        "repo": "chen08209/FlClash",
        "tag_prefix": "v",
        "sums_asset": "SHA256SUMS",
        "arch_files": {
            "on_arm": "FlClash-{version}-macos-arm64.dmg",
            "on_intel": "FlClash-{version}-macos-amd64.dmg",
        },
    },
}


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
    line = m.group(0).strip()
    if line.startswith("version {"):
        return None  # hash form, skip
    vm = re.search(r'version\s+"([^"]+)"', line)
    return vm.group(1) if vm else None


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


def parse_sums(text):
    """SHA256SUMS lines: '<64hex>  [./]<filename>' -> {filename: digest}."""
    out = {}
    for line in text.splitlines():
        m = re.match(r"^\s*([0-9a-fA-F]{64})\s+(?:\./)?(\S+)\s*$", line)
        if m:
            out[m.group(2)] = m.group(1).lower()
    return out


def fetch_sums(cfg, version):
    """Read the release's checksum asset via the GitHub API.

    Direct `.../releases/download/...` URLs often 504 behind the proxy, while
    api.github.com is reachable; the asset endpoint redirects to the same blob.
    Only the small sums file is fetched — never the dmg/exe/AppImage itself.
    """
    tag = cfg["tag_prefix"] + version
    base = "https://api.github.com/repos/" + cfg["repo"]
    meta = sh(["curl", "-sL", "--max-time", "30", base + "/releases/tags/" + tag])
    if meta.returncode != 0 or not meta.stdout.strip():
        raise RuntimeError("release metadata 获取失败")
    try:
        assets = json.loads(meta.stdout).get("assets", [])
    except (ValueError, AttributeError):
        raise RuntimeError("release metadata 不是 JSON（可能被网关拦截）")
    asset_id = next((a.get("id") for a in assets if a.get("name") == cfg["sums_asset"]), None)
    if asset_id is None:
        raise RuntimeError("release 无 %s 资产" % cfg["sums_asset"])
    raw = sh(["curl", "-sL", "--max-time", "30", "-H", "Accept: application/octet-stream",
              base + "/releases/assets/" + str(asset_id)])
    if raw.returncode != 0 or "<html" in raw.stdout[:300].lower():
        raise RuntimeError("%s 下载失败（网关/超时）" % cfg["sums_asset"])
    sums = parse_sums(raw.stdout)
    if not sums:
        raise RuntimeError("%s 内容为空或格式不符" % cfg["sums_asset"])
    return sums


def rewrite_sums_cask(text, version, cfg, sums):
    # [ \t] 而非 \s：\s 含换行，贪婪的 `\s*$` 会吃掉 version 行后的空行。
    new_text, n = re.subn(
        r'(?m)^([ \t]*)version[ \t]+"[^"]+"[ \t]*$',
        lambda m: m.group(1) + 'version "' + version + '"',
        text, count=1)
    if n != 1:
        raise RuntimeError("cask 未找到 version 行")
    for block, tmpl in cfg["arch_files"].items():
        fn = tmpl.format(version=version)
        digest = sums.get(fn) or sums.get("./" + fn)
        if not digest:
            raise RuntimeError("SHA256SUMS 缺 " + fn)
        pat = re.compile(r'(^[ \t]*' + re.escape(block) + r'[ \t]+do\b[\s\S]*?^[ \t]*end[ \t]*$)', re.M)
        m = pat.search(new_text)
        if not m:
            raise RuntimeError("cask 缺 " + block + " 块")
        new_block, k = re.subn(r'sha256\s+"[0-9a-fA-F]{64}"',
                               'sha256 "' + digest + '"', m.group(1), count=1)
        if k != 1:
            raise RuntimeError(block + " 块内未找到 sha256")
        new_text = new_text[:m.start()] + new_block + new_text[m.end():]
    return new_text


def bump_sums_casks(latest_map):
    changed = []
    for name, cfg in SHA256SUMS_CASKS.items():
        latest = latest_map.get(name)
        if not latest:
            continue
        path = CASKS / (name + ".rb")
        if not path.exists():
            continue
        cur = cask_current_version(path)
        if not cur or cur == latest:
            continue
        print(f"  {name}: {cur} -> {latest} (SHA256SUMS)")
        try:
            sums = fetch_sums(cfg, latest)
            path.write_text(rewrite_sums_cask(path.read_text(), latest, cfg, sums))
            changed.append(name)
        except Exception as e:
            print(f"    FAILED (SHA256SUMS): {e}", file=sys.stderr)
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
    all_cask_paths = candidates("cask")
    formula_latest = livecheck_all("formulae", [p.stem for p in formula_paths])
    # SHA256SUMS-driven casks still need a livecheck result, so query them too.
    cask_latest = livecheck_all("casks", [p.stem for p in all_cask_paths])
    generic_cask_paths = [p for p in all_cask_paths if p.stem not in SHA256SUMS_CASKS]

    print(f"==> {len(formula_paths)} formulae / {len(all_cask_paths)} casks eligible; "
          f"livecheck found {len(formula_latest)} / {len(cask_latest)} with a latest version")
    changed = bump("formula", formula_paths, formula_latest)
    changed += bump("cask", generic_cask_paths, cask_latest)
    changed += bump_sums_casks(cask_latest)

    if changed:
        print(f"==> bumped {len(changed)}: {' '.join(changed)}")
    else:
        print("==> nothing to bump")
    return 0


if __name__ == "__main__":
    sys.exit(main())