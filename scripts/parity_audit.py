#!/usr/bin/env python3
"""Cross-platform parity auditor for the Homebrew tap + Scoop bucket.

This repo ships the same software to three targets:

  * Windows  -> Scoop manifest   ``bucket/<name>.json``
  * macOS    -> Homebrew         ``Formula/<name>.rb`` or ``Casks/<name>.rb``
  * Linux    -> Homebrew         ``Formula/<name>.rb``

The failure mode this tool exists for: an upstream project releases for a
platform we do not cover here (e.g. FlClash ships a Linux AppImage but the tap
only had a macOS cask), and nobody notices because nobody diffs the whole set.

It works by:

  1. Inventory  - scan Formula/Casks/bucket, work out which platforms each
                  package is published for *in this repo*.
  2. Probe      - query each upstream GitHub repo's latest release and
                  classify its assets into windows / macos / linux.
  3. Diff       - repo coverage  vs  upstream availability  => gaps.
  4. Report / emit - print a matrix, or (--emit) generate the missing
                  formula / cask / manifest skeletons for review.

Examples
--------
    python3 scripts/parity_audit.py                 # markdown report
    python3 scripts/parity_audit.py --json
    python3 scripts/parity_audit.py --only flclash karing multica
    python3 scripts/parity_audit.py --no-network     # inventory only
    python3 scripts/parity_audit.py --emit           # write missing entries
    python3 scripts/parity_audit.py --check          # exit 1 when gaps exist

Network access is unauthenticated unless GITHUB_TOKEN is set (raises the
GitHub API rate limit from 60/h to 5000/h). Failures are recorded as
``unknown`` and never reported as gaps, so flaky CI never invents work.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FORMULA_DIR = ROOT / "Formula"
CASK_DIR = ROOT / "Casks"
BUCKET_DIR = ROOT / "bucket"
CACHE_FILE = ROOT / ".parity-cache.json"
CACHE_TTL = 6 * 3600  # seconds; stale upstream data is worse than a re-fetch

PLATFORMS = ("windows", "macos", "linux")

# Upstream occasionally reuses old version numbers in asset filenames even
# though the release tag is current. Keep those exceptions explicit so real
# version/url drift is still reported.
URL_VERSION_EXCEPTIONS = {
    "bucket/openclaw-manager.json": {"0.0.11"},  # v0.0.12 still ships 0.0.11 filenames
}

# ---------------------------------------------------------------------------
# asset classification
# ---------------------------------------------------------------------------
LIN_HINTS = re.compile(r"(linux|\.appimage$|\.deb$|\.rpm$)", re.I)
MAC_HINTS = re.compile(r"(macos|darwin|osx|[-_.]mac(?:[-_.]|$)|\.dmg$|\.pkg$)", re.I)
WIN_HINTS = re.compile(r"(windows|win64|win32|[-_.]win(?:[-_.]|$)|\.exe$|\.msi$)", re.I)
# release clutter that is never a platform payload
SKIP_ASSET = re.compile(
    r"(\.blockmap$|\.ya?ml$|\.txt$|\.sha256$|\.asc$|\.sig$|\.sigstore$|\.spdx$|\.intoto$|"
    r"\.json$|sha256sums|source\s*code|\.zsync$|\.torrent$)",
    re.I,
)
# source/manifest clutter in a repo URL
BAD_OWNERS = {"releases", "features", "sponsors", "orgs", "topics", "marketplace"}


@dataclass
class Entry:
    name: str
    kind: str  # formula | cask | scoop
    path: Path
    repo: str | None = None
    source: str = "other"  # github-release | npm | pypi | other
    platforms: set[str] = field(default_factory=set)
    version: str | None = None
    asset_urls: list[str] = field(default_factory=list)

    @property
    def key(self) -> str:
        return self.repo.lower() if self.repo else f"name:{self.name}"


# ---------------------------------------------------------------------------
# inventory
# ---------------------------------------------------------------------------
def find_repo(text: str) -> str | None:
    for owner, name in re.findall(r"github\.com/([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)", text):
        if owner.lower() in BAD_OWNERS:
            continue
        return f"{owner}/{(name[:-4] if name.endswith('.git') else name)}"
    return None


def detect_source(text: str) -> str:
    if "registry.npmjs.org" in text:
        return "npm"
    if re.search(r"pypi\.org|files\.pythonhosted\.org", text):
        return "pypi"
    if "/releases/download/" in text:
        return "github-release"
    return "other"


DL_EXT = re.compile(
    r"\.(?:dmg|pkg|zip|tar\.(?:gz|xz|bz2)|tgz|exe|msi|appimage|deb|rpm|gz|xz|7z)$", re.I
)


def literal_assets(text: str) -> list[str]:
    """Concrete download URLs (non-templated), ignoring #{version}/$version."""
    out = []
    for u in re.findall(r"https?://[^\s\"')\]]+", text):
        if "#{" in u or "$version" in u or "$url" in u:
            continue
        if "/releases/download/" in u or DL_EXT.search(u):
            out.append(u)
    return out


def formula_entry(path: Path) -> Entry:
    text = path.read_text()
    e = Entry(name=path.stem, kind="formula", path=path)
    e.repo = find_repo(text)
    e.source = detect_source(text)
    m = re.search(r'(?m)^\s*version "([^"]+)"', text)
    e.version = m.group(1) if m else None
    e.asset_urls = literal_assets(text)

    plats: set[str] = set()
    if re.search(r"on_linux\b", text) or re.search(r"depends_on :linux", text):
        plats.add("linux")
    if re.search(r"on_macos\b", text):
        plats.add("macos")
    if not plats:
        # No arch blocks: npm/pypi formulas are portable; a bare GitHub
        # binary formula is assumed mac+linux (the tap's default target).
        plats = {"macos", "linux"}
    e.platforms = plats
    return e


def cask_entry(path: Path) -> Entry:
    text = path.read_text()
    e = Entry(name=path.stem, kind="cask", path=path, platforms={"macos"})
    e.repo = find_repo(text)
    e.source = detect_source(text)
    m = re.search(r'(?m)^\s*version "([^"]+)"', text)
    e.version = m.group(1) if m else None
    e.asset_urls = literal_assets(text)
    return e


def scoop_entry(path: Path) -> Entry:
    data = json.loads(path.read_text())
    e = Entry(name=path.stem, kind="scoop", path=path, platforms={"windows"})
    blob = json.dumps(data, ensure_ascii=False)
    e.repo = find_repo(blob) or find_repo(data.get("homepage", ""))
    e.source = detect_source(blob)
    e.version = data.get("version")
    e.asset_urls = literal_assets(blob)
    return e


def read_inventory() -> list[Entry]:
    entries: list[Entry] = []
    entries += [formula_entry(p) for p in sorted(FORMULA_DIR.glob("*.rb"))]
    entries += [cask_entry(p) for p in sorted(CASK_DIR.glob("*.rb"))]
    entries += [scoop_entry(p) for p in sorted(BUCKET_DIR.glob("*.json"))]
    return entries


# ---------------------------------------------------------------------------
# upstream probe
# ---------------------------------------------------------------------------
def http_json(url: str, timeout: int = 30, retries: int = 3) -> dict | None:
    headers = {"User-Agent": "parity-audit", "Accept": "application/vnd.github+json"}
    token = os.getenv("GITHUB_TOKEN")
    if token and "api.github.com" in url:
        headers["Authorization"] = f"Bearer {token}"
    last = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return json.loads(resp.read())
        except urllib.error.HTTPError as err:
            if err.code == 404:
                return None
            last = err
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as err:
            last = err
        if attempt < retries - 1:
            time.sleep(2 * (attempt + 1))
    raise last if last else RuntimeError("unknown http error")


def classify_assets(assets: list[dict]) -> dict[str, list[dict]]:
    """asset name -> platforms it serves."""
    out: dict[str, list[dict]] = {p: [] for p in PLATFORMS}
    for a in assets:
        name = a.get("name", "")
        if SKIP_ASSET.search(name):
            continue
        hit = set()
        if LIN_HINTS.search(name):
            hit.add("linux")
        if WIN_HINTS.search(name):
            hit.add("windows")
        if MAC_HINTS.search(name):
            hit.add("macos")
        for p in hit:
            out[p].append(a)
    return out


def clean_version(tag: str) -> str:
    """v0.8.99 -> 0.8.99 ; rust-v0.162.1 -> 0.162.1 ; ODP -> ODP."""
    v = tag[1:] if tag.startswith("v") else tag
    stripped = re.sub(r"^[A-Za-z][A-Za-z-]*-v?", "", v)
    return stripped or v


class Prober:
    def __init__(self, cache_path: Path, enabled: bool = True):
        self.enabled = enabled
        self.cache: dict[str, dict] = {}
        if cache_path.exists():
            try:
                blob = json.loads(cache_path.read_text())
                if isinstance(blob, dict) and "fetched_at" in blob:
                    if time.time() - blob["fetched_at"] < CACHE_TTL:
                        self.cache = blob.get("repos", {})
            except (json.JSONDecodeError, OSError, TypeError):
                self.cache = {}

    def probe(self, repo: str) -> dict:
        """{version, platforms:{p:[{name,url,sha}]}, license, ok}"""
        if not self.enabled:
            return {"ok": False, "reason": "network disabled"}
        if repo in self.cache:
            return self.cache[repo]
        result: dict
        try:
            data = http_json(f"https://api.github.com/repos/{repo}/releases/latest")
        except Exception as err:  # noqa: BLE001 - reported, not raised
            result = {"ok": False, "reason": f"{err!r:.80}"}
            self.cache[repo] = result
            return result
        if not data:
            result = {"ok": False, "reason": "no releases"}
            self.cache[repo] = result
            return result

        by_plat = classify_assets(data.get("assets", []))
        plats = {}
        for p, items in by_plat.items():
            if not items:
                continue
            plats[p] = [
                {
                    "name": i["name"],
                    "url": i["browser_download_url"],
                    "sha": (i.get("digest") or "").removeprefix("sha256:"),
                }
                for i in items
            ]
        result = {
            "ok": True,
            "version": clean_version(data["tag_name"]),
            "platforms": plats,
        }
        self.cache[repo] = result
        return result

    def save(self, cache_path: Path) -> None:
        try:
            cache_path.write_text(json.dumps(
                {"fetched_at": int(time.time()), "repos": self.cache},
                indent=2, sort_keys=True,
            ))
        except OSError:
            pass


def official_available(kind: str, name: str) -> bool | None:
    """True/False/None(unknown) - is this package in the official channels?"""
    tries: list[str] = []
    if kind == "formula":
        tries.append(f"https://formulae.brew.sh/api/formula/{name}.json")
    elif kind == "cask":
        tries.append(f"https://formulae.brew.sh/api/cask/{name}.json")
    elif kind == "scoop":
        for b in ("Extras", "Main"):
            tries.append(
                f"https://raw.githubusercontent.com/ScoopInstaller/{b}/master/bucket/{name}.json"
            )
    unknown = False
    for url in tries:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "parity-audit"})
            with urllib.request.urlopen(req, timeout=15) as resp:
                if resp.status == 200:
                    return True
        except urllib.error.HTTPError as err:
            if err.code == 404:
                continue
            unknown = True
        except Exception:  # noqa: BLE001
            unknown = True
    return None if unknown else False


# ---------------------------------------------------------------------------
# analysis
# ---------------------------------------------------------------------------
@dataclass
class Group:
    key: str
    repo: str | None
    names: dict[str, set[str]]  # platform -> entry names
    entries: list[Entry]
    upstream: dict
    official: dict[str, bool | None] = field(default_factory=dict)

    @property
    def covered(self) -> set[str]:
        return {p for p, names in self.names.items() if names}

    def gaps(self) -> dict[str, list[dict]]:
        """platform -> upstream assets, for platforms upstream ships but we don't."""
        if not self.upstream.get("ok"):
            return {}
        out = {}
        for p in PLATFORMS:
            if p in self.covered:
                continue
            if self.official.get(p):  # covered by an official channel
                continue
            assets = self.upstream["platforms"].get(p)
            if assets:
                out[p] = assets
        return out


def build_groups(entries: list[Entry]) -> list[Group]:
    groups: dict[str, Group] = {}
    for e in entries:
        g = groups.get(e.key)
        if g is None:
            g = Group(key=e.key, repo=e.repo, names={p: set() for p in PLATFORMS},
                      entries=[], upstream={})
            groups[e.key] = g
        g.entries.append(e)
        for p in e.platforms:
            g.names[p].add(e.name)
    return list(groups.values())


def version_url_mismatches(entries: list[Entry]) -> list[str]:
    """Catch e.g. a cask declaring 0.8.99 but downloading 0.8.92.

    Only concrete (non-templated) URLs are inspected. A version token that is a
    prefix of the declared version (or vice versa) is tolerated so build
    suffixes ("1.141.0-1791276758") and beta tags ("1.0.2b6") stay quiet.
    """
    warns = []
    token_re = re.compile(r"(?<![\d.])(\d+(?:\.\d+){1,3})(?![\d.])")

    def compatible(tok: str, declared: str) -> bool:
        core = declared.split("-")[0]
        return tok == declared or declared.startswith(tok) or tok.startswith(declared) \
            or core.startswith(tok) or tok.startswith(core)

    for e in entries:
        if not e.version or e.source not in ("github-release", "other"):
            continue
        allowed = URL_VERSION_EXCEPTIONS.get(str(e.path.relative_to(ROOT)), set())
        for url in e.asset_urls:
            bad = next(
                (t for t in token_re.findall(url)
                 if t not in allowed and not compatible(t, e.version)),
                None,
            )
            if bad:
                warns.append(
                    f"{e.path.relative_to(ROOT)}: version={e.version} but url embeds {bad}"
                )
                break
    return warns


# ---------------------------------------------------------------------------
# rendering
# ---------------------------------------------------------------------------
MARK = {"windows": "W", "macos": "M", "linux": "L"}


def render_markdown(groups: list[Group], warns: list[str]) -> str:
    gap_groups = [g for g in groups if g.gaps()]
    # same upstream served by >1 entry name (case-insensitive). Informational:
    # e.g. codebuddy/codebuddy-code, or a CLI formula + a GUI cask.
    multi = [
        g for g in groups
        if len({n.lower() for names in g.names.values() for n in names}) > 1
    ]

    lines = ["# Cross-platform parity audit", ""]
    lines.append(f"- packages scanned: **{sum(len(g.entries) for g in groups)}** "
                 f"in **{len(groups)}** upstream groups")
    lines.append(f"- groups with gaps: **{len(gap_groups)}**")
    lines.append(f"- multi-entry upstreams: **{len(multi)}**")
    lines.append(f"- version/url warnings: **{len(warns)}**")
    lines.append("")

    if gap_groups:
        lines.append("## Gaps (upstream ships a platform we don't cover)")
        lines.append("")
        lines.append("| package | repo | version | covered | missing (upstream assets) |")
        lines.append("|---|---|---|---|---|")
        for g in sorted(gap_groups, key=lambda g: g.key):
            covered = "/".join(MARK[p] for p in PLATFORMS if p in g.covered) or "-"
            for p, assets in sorted(g.gaps().items()):
                names = ", ".join(a["name"] for a in assets[:3])
                more = "" if len(assets) <= 3 else f" (+{len(assets) - 3})"
                label = ", ".join(sorted({n for names_ in g.names.values() for n in names_})) or "-"
                lines.append(f"| {label} | {g.repo} | {g.upstream.get('version', '?')} | "
                             f"{covered} | **{p}**: {names}{more} |")
        lines.append("")

    if multi:
        lines.append("## Multi-entry upstreams (same repo, several entry names)")
        lines.append("")
        for g in sorted(multi, key=lambda g: g.key):
            parts = "; ".join(f"{p}={sorted(n)}" for p, n in g.names.items() if n)
            lines.append(f"- `{g.repo}` -> {parts}")
        lines.append("")

    if warns:
        lines.append("## Version/url inconsistencies")
        lines.append("")
        for w in warns:
            lines.append(f"- {w}")
        lines.append("")

    if not (gap_groups or warns):
        lines.append("No cross-platform gaps detected. ")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------
# emit (auto-supplement)
# ---------------------------------------------------------------------------
def _camel(s: str) -> str:
    return "".join(w.capitalize() for w in re.split(r"[^a-z0-9]+", s.lower()) if w)


def _first(assets: list[dict], *needles: str) -> dict | None:
    for a in assets:
        if all(n.lower() in a["name"].lower() for n in needles):
            return a
    return None


def emit_formula(slot: str, g: Group, out_dir: Path) -> str | None:
    # only AppImage payloads can use the portable extract-and-run template;
    # .deb/.rpm/.tar.gz need hand-written install logic.
    assets = [
        a for a in g.upstream["platforms"].get("linux", [])
        if a["name"].lower().endswith(".appimage")
    ]
    if not assets:
        return None
    amd = _first(assets, "amd64") or _first(assets, "x86_64") or _first(assets, "x64")
    arm = _first(assets, "arm64") or _first(assets, "aarch64")
    top = amd or arm or assets[0]
    version = g.upstream["version"]
    body = [
        f"class {_camel(slot)} < Formula",
        f'  desc "{slot} (Linux AppImage)"',
        f'  homepage "https://github.com/{g.repo}"',
        f'  version "{version}"',
        "",
        "  livecheck do",
        "    url :stable",
        "    strategy :github_latest",
        "  end",
        "",
        "  depends_on :linux",
        "",
        f'  url "{top["url"]}"',
        f'  sha256 "{top["sha"]}"',
    ]
    if arm and arm is not top:
        body += [
            "",
            "  on_linux do",
            "    on_arm do",
            f'      url "{arm["url"]}"',
            f'      sha256 "{arm["sha"]}"',
            "    end",
            "  end",
        ]
    body += [
        "",
        "  def install",
        f'    libexec.install Dir.glob("*.AppImage").first => "{slot}.AppImage"',
        f'    (bin/"{slot}").write_env_script libexec/"{slot}.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"',
        "  end",
        "",
        "  test do",
        f'    assert_predicate libexec/"{slot}.AppImage", :exist?',
        "  end",
        "end",
        "",
    ]
    path = out_dir / "Formula" / f"{slot}.rb"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(body))
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)


def emit_cask(slot: str, g: Group, out_dir: Path) -> str | None:
    assets = [
        a for a in g.upstream["platforms"].get("macos", [])
        if a["name"].lower().endswith((".dmg", ".pkg"))
    ]
    if not assets:
        return None
    uni = _first(assets, "universal")
    arm = _first(assets, "arm64") or _first(assets, "aarch64")
    intel = _first(assets, "amd64") or _first(assets, "x64") or _first(assets, "intel")
    version = g.upstream["version"]
    body = [f'cask "{slot}" do', f'  version "{version}"', ""]
    if uni or not (arm and intel):
        single = uni or arm or intel or assets[0]
        body += [f'  sha256 "{single["sha"]}"', "", f'  url "{single["url"]}"']
    else:
        body += ["  on_arm do", f'    sha256 "{arm["sha"]}"', "", f'    url "{arm["url"]}"', "  end"]
        body += ["  on_intel do", f'    sha256 "{intel["sha"]}"', "", f'    url "{intel["url"]}"', "  end"]
    body += [
        "",
        f'  name "{_camel(slot)}"  # TODO verify',
        f'  desc "{slot}"  # TODO fill in',
        f'  homepage "https://github.com/{g.repo}"',
        "",
        "  livecheck do",
        "    url :url",
        "    strategy :github_latest",
        "  end",
        "",
        "  depends_on :macos",
        "",
        f'  app "{_camel(slot)}.app"  # TODO verify app bundle name',
        "end",
        "",
    ]
    path = out_dir / "Casks" / f"{slot}.rb"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(body))
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)


def emit_scoop(slot: str, g: Group, out_dir: Path) -> str | None:
    assets = g.upstream["platforms"].get("windows", [])
    zips = [a for a in assets if a["name"].lower().endswith(".zip")]
    if not zips:
        # installer exe needs hand-tuned extraction; leave a stub note
        return None
    version = g.upstream["version"]
    arch = {}
    for a in zips:
        key = "arm64" if re.search(r"arm64|aarch64", a["name"], re.I) else "64bit"
        arch.setdefault(key, a)
    data = {
        "version": version,
        "description": f"{_camel(slot)} CLI",
        "homepage": f"https://github.com/{g.repo}",
        "architecture": {
            k: {"url": a["url"], "hash": a["sha"]} for k, a in sorted(arch.items())
        },
        "checkver": {"github": f"https://github.com/{g.repo}"},
        "autoupdate": {
            "architecture": {
                k: {"url": re.sub(re.escape(version), "$version", a["url"], count=1)}
                for k, a in sorted(arch.items())
            }
        },
    }
    path = out_dir / "bucket" / f"{slot}.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=4, ensure_ascii=False) + "\n")
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)


def run_emit(groups: list[Group], out_dir: Path) -> tuple[list[str], list[str]]:
    written: list[str] = []
    skipped: list[str] = []
    for g in groups:
        gaps = g.gaps()
        if not gaps:
            continue
        names = sorted({n.lower() for names_ in g.names.values() for n in names_})
        if len(names) > 1:
            # several entry names share this upstream: generating more would
            # guess wrong. Surface it for a human instead.
            skipped.append(f"{g.repo or g.key}: ambiguous names {names}")
            continue
        slot = names[0] if names else re.sub(
            r"[^a-z0-9]+", "-", (g.repo or g.key).split("/")[-1].lower()
        ).strip("-")
        for plat, emitter in (("linux", emit_formula), ("macos", emit_cask),
                              ("windows", emit_scoop)):
            if plat in gaps:
                p = emitter(slot, g, out_dir)
                if p:
                    written.append(p)
    return written, skipped


# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--json", action="store_true", help="machine-readable output")
    ap.add_argument("--only", nargs="+", metavar="NAME", help="limit to these package names/repos")
    ap.add_argument("--no-network", action="store_true", help="skip upstream probing")
    ap.add_argument("--no-official", action="store_true", help="skip official channel checks")
    ap.add_argument("--emit", action="store_true", help="write missing entries")
    ap.add_argument("--out", type=Path, default=ROOT, help="emit destination (default repo root)")
    ap.add_argument("--check", action="store_true", help="exit 1 when gaps are found")
    args = ap.parse_args()

    all_entries = read_inventory()
    if args.only:
        want = {w.lower() for w in args.only}
        # match by entry name or repo, then keep every entry of the matched
        # upstream group (so "--only multica" also pulls in multica-cli).
        keys = {
            e.key for e in all_entries
            if e.name.lower() in want or (e.repo and e.repo.lower() in want)
        }
        entries = [e for e in all_entries if e.key in keys]
    else:
        entries = all_entries

    groups = build_groups(entries)

    prober = Prober(CACHE_FILE, enabled=not args.no_network)
    for g in groups:
        if not g.repo:
            continue
        # npm/pypi packages are portable by construction; no asset probing needed
        if all(e.source in ("npm", "pypi") for e in g.entries):
            continue
        g.upstream = prober.probe(g.repo)
    if not args.no_network:
        prober.save(CACHE_FILE)

    if not args.no_official and not args.no_network:
        for g in groups:
            if not g.upstream.get("ok"):
                continue
            for p in PLATFORMS:
                if p in g.covered or p not in g.upstream["platforms"]:
                    continue
                kind = "scoop" if p == "windows" else ("formula" if p == "linux" else "cask")
                n = (g.repo or g.key).split("/")[-1].lower()
                g.official[p] = official_available(kind, n)

    warns = version_url_mismatches(entries)

    if args.json:
        payload = {
            "groups": [
                {
                    "repo": g.repo,
                    "names": {p: sorted(n) for p, n in g.names.items() if n},
                    "covered": sorted(g.covered),
                    "upstream": g.upstream,
                    "gaps": {p: [a["name"] for a in v] for p, v in g.gaps().items()},
                }
                for g in groups
            ],
            "version_url_warnings": warns,
        }
        print(json.dumps(payload, indent=2, ensure_ascii=False))
    else:
        print(render_markdown(groups, warns))

    if args.emit:
        written, skipped = run_emit(groups, args.out)
        if written:
            print("\nEmitted (review before merging):")
            for w in written:
                print(f"  + {w}")
        if skipped:
            print("\nSkipped (needs a human decision):")
            for s in skipped:
                print(f"  ? {s}")
        if not written and not skipped:
            print("\nNothing to emit.")

    gaps = sum(len(g.gaps()) for g in groups)
    if args.check and gaps:
        print(f"\n::error:: {gaps} cross-platform gap(s) detected", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
