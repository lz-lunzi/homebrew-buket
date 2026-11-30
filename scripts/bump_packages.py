#!/usr/bin/env python3
"""Batch-bump outdated Homebrew formulae and casks in this tap.

Replaces the per-file bash loop in ci.yml's "Bump formulae"/"Bump casks" steps:
one `brew livecheck --json` call returns every package's current/latest version,
so we avoid ~100 sequential livecheck invocations (each ~3-17s) and the
awk/sed text-parsing that broke on ANSI escapes.

Generic GitHub release bumping (zero per-package config):
  * derive owner/repo from any `github.com/...` url or homepage in the file
  * locate the release matching the new version (tag template from the existing
    `.../releases/download/<tag>/` url, then `v<version>` / `<version>`, then a
    scan of recent releases)
  * read each asset's **official sha256 from the GitHub Release API `digest`
    field** — no artifact is ever downloaded, per AGENTS「校验值获取（禁止下载算哈希）」
  * render every url (`#{version}` interpolation *and* hard-coded old versions)
  * pair each 64-hex `sha256` line with its nearest url line and replace it
    with that asset's digest (handles `on_arm`/`on_intel`, nested
    `on_macos`/`on_linux` blocks, and plain single-asset formulae/casks)
  * casks with `sha256 :no_check` only need version+url rewritten — no API call

Nothing here is a whitelist: any package whose urls point at GitHub releases is
handled automatically. Non-GitHub packages, missing digests, or unpaired
sha256 lines fall back to `brew bump-{formula,cask}-pr` (and report FAILED if
that fails too). `version { ... }` hash-form casks are still skipped (no single
version line to compare).

Skips, in order:
  * files already marked `disable!` / `deprecate!` (retired)
  * multi-arch binary formulae (`on_macos do` / `on_linux do` blocks) — handled
    by update_multiarch.rb
  * Virtualenv formulae (resources must match the livecheck result)
  * casks whose `version` line is a `version:` hash (arm/intel/linux split)
  * packages with no livecheck result or already at latest
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import quote

REPO = Path(__file__).resolve().parent.parent
FORMULAE = REPO / "Formula"
CASKS = REPO / "Casks"

DISABLE_RE = re.compile(r"^\s*(deprecate!|disable!)\s", re.MULTILINE)
MULTIARCH_RE = re.compile(r"^\s*on_(?:macos|linux)\s+do\b", re.MULTILINE)
VIRTUALENV_RE = re.compile(r"^\s*Virtualenv\b", re.MULTILINE)
CASK_VERSION_RE = re.compile(r'^\s*version\s+(?:"[^"]+"|\d[\w.]*|\{.*\})\s*$', re.MULTILINE)

GITHUB_REPO_RE = re.compile(r'github\.com[/:]([^\s"\'/]+)/([^\s"\'/#?]+)')
DOWNLOAD_TAG_RE = re.compile(r'/releases/download/([^/"\']+)/')
VERSION_LINE_RE = re.compile(r'^([ \t]*)version[ \t]+"([^"]+)"[ \t]*$')
URL_LINE_RE = re.compile(r'^([ \t]*)url[ \t]+"([^"]+)"[ \t]*$')
SHA256_LINE_RE = re.compile(r'^([ \t]*sha256[ \t]*(?:arm|intel)?:[ \t]*)"([0-9a-fA-F]{64})"([ \t]*,?)[ \t]*$')

# A sha256 line and its url are adjacent in Homebrew DSL; cap the distance so
# a stray line is never paired with an unrelated url.
MAX_PAIR_DISTANCE = 10


class DigestUnavailable(Exception):
    """Raised when a sha256 line cannot be resolved to an official digest."""


def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def current_version_json(name):
    """Stable version from `brew info --json=v2` (formulae only).

    Always query the full tap name: a bare token that also exists as an
    official cask (karing, paseo, …) resolves to the cask and returns an
    empty formulae list, which made the bumper silently skip the formula.
    """
    r = sh(["brew", "info", "--json=v2", "--quiet", "lz-lunzi/buket/" + name])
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


# ---------------------------------------------------------------------------
# Generic GitHub release bumping
# ---------------------------------------------------------------------------

def github_repo(text):
    m = GITHUB_REPO_RE.search(text)
    if not m:
        return None
    return m.group(1) + "/" + re.sub(r"\.git$", "", m.group(2))


def render_url(url, cur, version):
    """Fully rendered url — used only to match a release asset's basename."""
    out = url.replace("#{version}", version)
    if cur and cur != version:
        out = re.sub(r"(?<![\d.])" + re.escape(cur) + r"(?![\d.])",
                     lambda _m: version, out)
    return out


def rewrite_url_line(url, cur, version):
    """What to write back: keep `#{version}` interpolation templates intact
    (brew resolves them), only replace hard-coded old version numbers."""
    if "#{version}" in url:
        return url
    if cur and cur != version:
        return re.sub(r"(?<![\d.])" + re.escape(cur) + r"(?![\d.])",
                      lambda _m: version, url)
    return url


def api_get(url):
    cmd = ["curl", "-sL", "--max-time", "30", "-H", "Accept: application/vnd.github+json"]
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("HOMEBREW_GITHUB_API_TOKEN")
    if token:
        cmd += ["-H", "Authorization: Bearer " + token]
    cmd.append(url)
    r = sh(cmd)
    if r.returncode != 0 or not r.stdout.strip():
        return None
    try:
        return json.loads(r.stdout)
    except json.JSONDecodeError:
        return None


def tag_candidates(text, cur, version):
    tags = []
    m = DOWNLOAD_TAG_RE.search(text)
    if m:
        tags.append(render_url(m.group(1), cur, version))
    tags += ["v" + version, version]
    seen, out = set(), []
    for t in tags:
        if t and t not in seen:
            seen.add(t)
            out.append(t)
    return out


def find_release(repo, cur, version, text):
    base = "https://api.github.com/repos/" + repo
    for tag in tag_candidates(text, cur, version):
        d = api_get(base + "/releases/tags/" + quote(tag, safe=""))
        if isinstance(d, dict) and d.get("assets"):
            return d
    rels = api_get(base + "/releases?per_page=30")
    if isinstance(rels, list):
        for rel in rels:
            if version in (rel.get("tag_name") or ""):
                return rel
    return None


def digest_map(release):
    """GitHub Release API exposes `digest: sha256:...` per asset (no download)."""
    out = {}
    for a in release.get("assets", []):
        d = a.get("digest") or ""
        if d.startswith("sha256:"):
            out[a.get("name", "")] = d[7:].lower()
    return out


def pair_sha_to_url(lines):
    urls, shas = [], []
    for i, line in enumerate(lines):
        m = URL_LINE_RE.match(line)
        if m:
            urls.append((i, m.group(2)))
        m = SHA256_LINE_RE.match(line)
        if m:
            shas.append((i, m.group(2)))
    used, pairs = set(), []
    for si, _ in shas:
        best = None
        for ui, _ in urls:
            if ui in used:
                continue
            d = abs(ui - si)
            if best is None or d < best[0]:
                best = (d, ui)
        if best and best[0] <= MAX_PAIR_DISTANCE:
            used.add(best[1])
            pairs.append((si, best[1]))
        else:
            pairs.append((si, None))
    return pairs


def rewrite_arch_cask(text, cur, version, digests):
    """Rewrite casks that use `sha256 arm: "...", intel: "..."` (intel may be
    on a continuation line) with a single `#{arch}`-interpolated url.
    Raises DigestUnavailable rather than guessing."""
    lines = text.split("\n")
    out = list(lines)

    for i, line in enumerate(lines):
        m = VERSION_LINE_RE.match(line)
        if m:
            out[i] = m.group(1) + 'version "' + version + '"'
            break
    else:
        raise DigestUnavailable("arch cask: no version line")

    arch_vals = {}
    am = re.search(
        r'^[ \t]*arch[ \t]+arm[ \t]*:[ \t]*"([^"]+)"[ \t]*,[ \t]*intel[ \t]*:[ \t]*"([^"]+)"',
        text, re.M)
    if am:
        arch_vals["arm"] = am.group(1)
        arch_vals["intel"] = am.group(2)
    arch_vals.setdefault("arm", "arm64")
    arch_vals.setdefault("intel", "x64")

    url_tpl = None
    for i, line in enumerate(lines):
        m = URL_LINE_RE.match(line)
        if m and "#{arch}" in m.group(2):
            url_tpl = m.group(2)
            break
    if url_tpl is None:
        raise DigestUnavailable("arch cask: no #{arch} url line")

    sha_entries = []
    i = 0
    while i < len(lines):
        line = lines[i]
        m = re.match(
            r'^([ \t]*)sha256[ \t]+arm[ \t]*:[ \t]*"([0-9a-fA-F]{64})"([ \t]*,?)[ \t]*$', line)
        if m:
            indent, arm_hash, tail = m.group(1), m.group(2), m.group(3)
            sha_entries.append((i, "arm", indent, arm_hash, tail))
            if i + 1 < len(lines):
                m2 = re.match(
                    r'^([ \t]*)intel[ \t]*:[ \t]*"([0-9a-fA-F]{64})"([ \t]*,?)[ \t]*$', lines[i + 1])
                if m2:
                    sha_entries.append((i + 1, "intel", m2.group(1), m2.group(2), m2.group(3)))
                    i += 2
                    continue
            i += 1
            continue
        m3 = re.match(
            r'^([ \t]*)sha256[ \t]+intel[ \t]*:[ \t]*"([0-9a-fA-F]{64})"([ \t]*,?)[ \t]*$', line)
        if m3:
            sha_entries.append((i, "intel", m3.group(1), m3.group(2), m3.group(3)))
        i += 1

    if not sha_entries:
        raise DigestUnavailable("arch cask: no arch sha256 lines")

    for j, line in enumerate(lines):
        if re.match(r'^[ \t]*sha256\b', line) and ":no_check" not in line:
            covered = any(k == j for k, *_ in sha_entries)
            if not covered:
                raise DigestUnavailable("arch cask: unrecognized sha256 form: " + line.strip())

    for li, arch, indent, _old, tail in sha_entries:
        rendered = url_tpl.replace("#{version}", version).replace("#{arch}", arch_vals[arch])
        base = rendered.rsplit("/", 1)[-1].split("?")[0].split("#")[0]
        d = digests.get(base)
        if not d:
            raise DigestUnavailable("arch cask: release missing asset " + base)
        if arch == "arm":
            if tail.strip() == ",":
                out[li] = indent + 'sha256 arm:   "' + d + '",'
            else:
                out[li] = indent + 'sha256 arm:   "' + d + '"'
        else:
            out[li] = indent + 'intel: "' + d + '"' + tail

    return "\n".join(out)


def rewrite_github(text, cur, version, digests):
    """Pure text rewrite. Raises DigestUnavailable rather than writing a wrong hash."""
    lines = text.split("\n")
    out = list(lines)
    rendered = {}

    for i, line in enumerate(lines):
        m = VERSION_LINE_RE.match(line)
        if m:
            out[i] = m.group(1) + 'version "' + version + '"'
            break
    else:
        raise DigestUnavailable("未找到 version 行")

    for i, line in enumerate(lines):
        m = URL_LINE_RE.match(line)
        if m:
            u = m.group(2)
            rendered[i] = render_url(u, cur, version)     # 匹配 release asset
            nu = rewrite_url_line(u, cur, version)          # 写回：保留模板
            if nu != u:
                out[i] = line.replace(u, nu, 1)

    for i, line in enumerate(lines):
        if re.match(r'^[ 	]*sha256', line) and not SHA256_LINE_RE.match(line) and ":no_check" not in line:
            raise DigestUnavailable("unrecognized sha256 form: " + line.strip())

    for si, ui in pair_sha_to_url(lines):
        if ui is None or ui not in rendered:
            raise DigestUnavailable("sha256 行找不到就近 url")
        base = rendered[ui].rsplit("/", 1)[-1].split("?")[0].split("#")[0]
        d = digests.get(base)
        if not d:
            raise DigestUnavailable("release 缺资产 %s 的 sha256" % base)
        m = SHA256_LINE_RE.match(lines[si])
        out[si] = m.group(1) + '"' + d + '"' + m.group(3)

    return "\n".join(out)


def github_release_bump(path, cur, version):
    """Bump one file from GitHub release metadata. False => let caller fall back."""
    text = path.read_text()
    repo = github_repo(text)
    if not repo or "/releases/download/" not in text:
        return False
    if re.search(r'^[ \t]*sha256[ \t]+(arm|intel)[ \t]*:', text, re.M):
        release = find_release(repo, cur, version, text)
        if not release:
            return False
        digests = digest_map(release)
        try:
            new_text = rewrite_arch_cask(text, cur, version, digests)
        except DigestUnavailable as e:
            print("    (arch cask rewrite failed, fallback: %s)" % e, file=sys.stderr)
            return False
        if new_text == text:
            return False
        path.write_text(new_text)
        return True
    pairs = pair_sha_to_url(text.split("\n"))
    digests = {}
    if pairs:
        release = find_release(repo, cur, version, text)
        if not release:
            return False
        digests = digest_map(release)
    try:
        new_text = rewrite_github(text, cur, version, digests)
    except DigestUnavailable as e:
        print(f"    (GitHub digest 不可用，回退: {e})", file=sys.stderr)
        return False
    if new_text == text:
        return False
    path.write_text(new_text)
    return True


def bump(kind, paths, latest_map):
    changed = []
    for path in sorted(paths):
        name = path.stem
        latest = latest_map.get(name)
        if not latest:
            continue
        cur = current_version_json(name) if kind == "formula" else cask_current_version(path)
        if not cur or cur == latest:
            continue
        print(f"  {name}: {cur} -> {latest}")
        if github_release_bump(path, cur, latest):
            print("    (GitHub release digest)")
            changed.append(name)
            continue
        cmd = ["brew", f"bump-{'formula' if kind == 'formula' else 'cask'}-pr",
               (name if kind == "cask" else "lz-lunzi/buket/" + name),
               "--version", latest, "--write-only", "--no-fork", "--no-audit"]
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
            continue  # arm/intel/linux split hash; no single version line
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
