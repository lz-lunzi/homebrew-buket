#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tap 结构 lint（纯标准库，无第三方依赖）。

用法：
  python3 scripts/tap_lint.py --staged   # 暂存区（pre-commit）
  python3 scripts/tap_lint.py --all      # 全部 tracked 文件（CI / install-hooks 自检）
  python3 scripts/tap_lint.py --hook     # stdin 读 git ref updates（pre-push）

退出码：0=通过 / 1=发现违规 / 2=脚本异常（fail-closed）

规则经过校准：只有「on_macos 无法为 macOS x86_64 解析出 URL」才报，
不要求所有跨平台 formula 都有顶层 url（其中 11 个在 on_macos 内有 on_intel 分支，合法）。
"""
import argparse
import os
import re
import subprocess
import sys

ROOT = ""

# 自身及包含标记字面量的文件不扫内容，避免自命中
SELF_EXEMPT = {
    "scripts/tap_lint.py",
    ".githooks/pre-commit",
    ".githooks/pre-push",
    "scripts/install-hooks.sh",
    ".github/workflows/ci.yml",
}

# 动态构造，源码里不出现 7 连字符字面量
MARK_L = "<" * 7
MARK_M = "=" * 7
MARK_R = ">" * 7

FINDINGS = []


def git(*args):
    # ROOT 尚未确定时（首次 rev-parse）用当前工作目录
    kw = dict(stdout=subprocess.PIPE, stderr=subprocess.PIPE,
              text=True, errors="replace")
    if ROOT:
        kw["cwd"] = ROOT
    return subprocess.run(["git", *args], **kw)


def add(path, lineno, rule, desc, fix):
    FINDINGS.append((path, str(lineno), rule, desc, fix))


def is_text(data):
    try:
        data.decode("utf-8")
        return True
    except UnicodeDecodeError:
        return False


def check_conflict(path, text):
    for n, line in enumerate(text.splitlines(), 1):
        s = line.lstrip()
        if s.startswith(MARK_L) or s.startswith(MARK_R) or s.rstrip() == MARK_M:
            add(path, n, "conflict-marker", "git 冲突标记残留",
                "手工解决冲突后重新提交（不要 git add 带标记的文件）")
            break


def check_formula(path, text):
    lines = text.splitlines()
    if not any(re.match(r"^  on_macos\s+do\b", l) for l in lines):
        return

    if any(re.match(r"^  url\s+[\"']", l) for l in lines):
        if not any(re.match(r"^  sha256\s+[\"']", l) for l in lines):
            add(path, "-", "url-without-sha256", "顶层 url 缺少配对顶层 sha256",
                "从对应 on_* 块复制官方 digest 补上 sha256")
        return

    i = next(k for k, l in enumerate(lines) if re.match(r"^  on_macos\s+do\b", l))
    j = next((k for k in range(i + 1, len(lines))
              if re.match(r"^  end\b", lines[k])), len(lines))
    body = lines[i + 1:j]

    # on_macos 块内有 4 空格直接 url（如 orca 之类）→ 合法
    if any(re.match(r"^    url\s+[\"']", l) for l in body):
        return

    # on_macos > on_intel / on_x64 子块内有 6 空格 url → 合法
    for k, l in enumerate(body):
        if re.match(r"^    on_(intel|x64)\s+do\b", l):
            e = next((m for m in range(k + 1, len(body))
                      if re.match(r"^    end\b", body[m])), len(body))
            if any(re.match(r"^      url\s+[\"']", x) for x in body[k + 1:e]):
                return

    add(path, i + 1, "macos-intel-url",
        "on_macos 无法为 macOS x86_64 解析出 URL（brew readall 模拟时报错）",
        "顶层补占位 url+sha256，或在 on_macos 内补 on_intel/on_x64 分支")


def check_cask(path, text):
    if not re.search(r"^\s*depends_on\b", text, re.M):
        add(path, "-", "cask-no-depends_on",
            "cask 无任何 depends_on（Linux readall 报 Missing Linux stanzas）",
            "加一行 depends_on :macos 表明这是 macOS-only cask")


def check_file(path, text):
    if path not in SELF_EXEMPT:
        check_conflict(path, text)
    if path.startswith("Formula/") and path.endswith(".rb"):
        check_formula(path, text)
    elif path.startswith("Casks/") and path.endswith(".rb"):
        check_cask(path, text)


def staged_items():
    r = git("diff", "--cached", "--name-only", "--diff-filter=ACM", "-z")
    if r.returncode != 0:
        raise RuntimeError("git diff --cached 失败: " + r.stderr.strip())
    for path in (p for p in r.stdout.split("\0") if p):
        s = git("show", ":" + path)
        if s.returncode != 0:
            continue
        data = s.stdout.encode("utf-8", errors="replace")
        if is_text(data):
            yield path, data.decode("utf-8", errors="replace")


def all_items():
    r = git("ls-files", "-z")
    if r.returncode != 0:
        raise RuntimeError("git ls-files 失败: " + r.stderr.strip())
    for path in (p for p in r.stdout.split("\0") if p):
        if not os.path.isfile(os.path.join(ROOT, path)):
            continue
        try:
            with open(os.path.join(ROOT, path), "rb") as f:
                data = f.read()
        except OSError:
            continue
        if is_text(data):
            yield path, data.decode("utf-8", errors="replace")


def hook_items():
    shas = []
    for line in sys.stdin.read().splitlines():
        parts = line.split()
        if len(parts) >= 4 and not re.fullmatch(r"0+", parts[1]):
            if parts[1] not in shas and git("cat-file", "-e", parts[1]).returncode == 0:
                shas.append(parts[1])
    seen = set()
    for sha in shas:
        r = git("ls-tree", "-r", "--name-only", "-z", sha)
        if r.returncode != 0:
            raise RuntimeError("git ls-tree 失败: " + r.stderr.strip())
        for path in (p for p in r.stdout.split("\0") if p):
            if path in seen:
                continue
            seen.add(path)
            s = git("show", "%s:%s" % (sha, path))
            if s.returncode != 0:
                continue
            data = s.stdout.encode("utf-8", errors="replace")
            if is_text(data):
                yield path, data.decode("utf-8", errors="replace")


def main():
    global ROOT
    ap = argparse.ArgumentParser(description="Homebrew tap 结构 lint")
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--staged", action="store_true", help="扫暂存区（pre-commit）")
    g.add_argument("--all", action="store_true", help="扫全部 tracked 文件")
    g.add_argument("--hook", action="store_true", help="stdin 读 ref updates（pre-push）")
    args = ap.parse_args()

    try:
        r = git("rev-parse", "--show-toplevel")
        if r.returncode != 0:
            raise RuntimeError("不在 git 仓库中")
        ROOT = r.stdout.strip()

        items = staged_items() if args.staged else all_items() if args.all else hook_items()
        count = 0
        for path, text in items:
            count += 1
            check_file(path, text)
    except Exception as e:
        print("[tap-lint] ❌ 检查异常（拒绝通过）: %s" % e, file=sys.stderr)
        return 2

    if FINDINGS:
        print("[tap-lint] ❌ 发现 %d 处结构问题：" % len(FINDINGS), file=sys.stderr)
        for path, line, rule, desc, fix in FINDINGS:
            print("  %s:%s [%s] %s → %s" % (path, line, rule, desc, fix), file=sys.stderr)
        return 1

    print("[tap-lint] ✅ 检查通过：%d 个文件" % count)
    return 0


if __name__ == "__main__":
    sys.exit(main())
