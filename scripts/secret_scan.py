#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
推送前敏感信息扫描器（纯标准库，无第三方依赖，跨平台）。

被 .githooks/pre-push 调用：扫描「即将 push 的 commits」里每个提交的新增行和
新增文件名，发现高置信真实凭证就 exit 1，git push 随之终止（fail-closed）。

独立用法：
  python3 scripts/secret_scan.py --hook          # pre-push：从 stdin 读 ref updates
  python3 scripts/secret_scan.py --all           # 扫当前工作区全部 tracked 文件
  python3 scripts/secret_scan.py --range A..B    # 扫指定提交范围
  python3 scripts/secret_scan.py --staged        # 扫暂存区（预留给 pre-commit）

规则来源见 AGENTS.md「推送前强制安全检查」与 memory/feedback_secret_scan_coverage.md：
除 key=value 外必须覆盖 sshpass -p、requirepass、htpasswd/bcrypt 哈希、中文
「密码：值」、私钥头、Basic/JWT、URL 内嵌凭证、内部 token 前缀、凭证类文件名。

注意：本文件绝不写入任何真实凭证值，只用形态正则（否则脚本自身即泄漏源）；
命中内容一律脱敏后再打印。
"""

import argparse
import os
import re
import subprocess
import sys

ROOT = None

# 工具自身文件不扫内容：里面全是正则字面量，会被自己的规则命中。
# 文件名检查仍然生效。
SELF_EXEMPT = {
    'scripts/secret_scan.py',
    '.githooks/pre-push',
    'scripts/install-hooks.sh',
    'scripts/git-push-guard.sh',
}

# 行级排除：示例、占位、脱敏标记、已知公开标识符。命中就跳过该行的内容规则。
BENIGN_LINE = re.compile(r'''(?ix)
      <REDACTED | \[REDACTED | REDACTED | xxxx | your[_-] | example | placeholder
    | REPLACE | CHANGEME | \$\{ | <[^>]*> | cs-sk-… | sk-… | sk-xxx | cpk-REPLACE
    | 见\s*stack | gitignored | 不入库 | sha256: | @sha256: | image:
    | RELAY_OWNER_PUBKEY | "response_id" | Account\s+ID | KV\s+transit
    | sanitize-payload | bcrypt\( | sk-\d{2,8}\b
''')

# 凭证类文件名（一律禁止入库；真实值放 gitignored stack.override.yml / .secrets.env）
CREDENTIAL_PATH = re.compile(r'''(?ix)
    (^|/)(
        htpasswd[^/]* | \.htpasswd | [^/]*\.pem | [^/]*\.key | [^/]*\.env
      | \.secrets\.env | [^/]*\.token | stack\.override\.ya?ml | sentinel\.conf
      | credentials[^/]*\.json | daemon-keypair\.json | id_rsa[^/]*
      | [^/]*\.p12 | [^/]*\.pfx | keystore[^/]* | [^/]*\.bak[^/]*
    )$
''')

INTERNAL_TOKEN = re.compile(r'(?i)(ovgm_|ovgw_|ovr-)[A-Za-z0-9]{12,}')
SSHPASS = re.compile(r'sshpass\s+-p\s+(\S+)')
REQUIREPASS = re.compile(r'(?i)requirepass\s+["\']([^"\']{4,})["\']')
# bcrypt/apr1 的 salt 与 hash 之间还有 '$'，必须把 '$' 并入字符类，
# 否则 '$2b$12$...' / '$apr1$salt$hash' 会断在第二个 '$' 上（历史漏报点）。
PASSWORD_HASH = re.compile(
    r'\$2[aby]\$[./A-Za-z0-9$]{20,}|\$apr1\$[./A-Za-z0-9$]{8,}|\{SHA\}[A-Za-z0-9+/=]{10,}')
PRIVATE_KEY = re.compile(r'-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----')
BASIC_AUTH = re.compile(r'(?i)Authorization:\s*Basic\s+([A-Za-z0-9+/=]{8,})')
JWT = re.compile(r'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.')
URL_CRED = re.compile(r'[a-z][a-z0-9+.-]*://([^/\s:@]+):([^/\s@]+)@')
TOKEN_PREFIX = re.compile(
    r'(sk-(proj-)?[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|'
    r'glpat-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|'
    r'cpk-[A-Za-z0-9]{12,}|cs-sk-[A-Za-z0-9]{12,})')
SECRET_ENV = re.compile(r'''(?ix)
    \b([A-Za-z0-9_]*(?:SECRET|TOKEN|PASSWORD|PASSWD|CREDENTIAL|ENCRYPTION_KEY|
       MANAGEMENT_KEY|MASTER_KEY|AUTH_SECRET|COOKIE_SECRET|SIGNING_SECRET|
       PRIVATE_KEY|API_KEY)[A-Za-z0-9_]*)\s*[:=]\s*["']?([^\s#"\'`,;]*)
''')
# 「密码：值」两种写法：反引号/引号包裹（含 **管理密码**: `值`），以及裸值
# 「密码」与值之间只允许标点/空白（不允许汉字或字母），否则会把
# 「密码文件 `data/.auth.json`」这类说明文字里的路径当成密码。
CN_PASSWORD_QUOTED = re.compile(r'''(?ix)
    (密码|口令|password|passwd|secret)[\s\*:：（）()\-–—]{0,8}
    [`"'（(]\s*([^`"'，,。）)\s]{4,})[`"'）)]?
''')
CN_PASSWORD_PLAIN = re.compile(
    r'(?i)(密码|口令|password|passwd)\s*[:：]\s*([^\s`"\',，。]{4,})')

KEY_DENY_SUFFIX = re.compile(
    r'(?i)(_ID|_ENABLED|_SECURE|_PATH|_FILE|_URL|_DIR|_NAME|_PORT|_HOST|_USERNAME|_EMAILS)$')
KEY_DENY_PREFIX = re.compile(r'(?i)^(REQUIRE_|ALLOW_|ENABLE_|DISABLE_|BUZZ_ALLOW_)')

FIX_OVERRIDE = '真实值迁到 gitignored <service>/stack.override.yml，主文件只留空 KEY='
FIX_REDACT = '删除该值或替换为 [REDACTED — 见 gitignored 凭证层]'
FIX_FILE = '该文件禁止入库：确认 .gitignore 覆盖，用 git rm --cached 移除（磁盘保留）'
FIX_SSHPASS = '改用 sshpass -e（由 SSHPASS 环境变量提供），不要在命令里写明文'
FIX_RUNTIME = '运行时生成配置不入库；凭证放 gitignored .secrets.env'

FINDINGS = []
SEEN = set()
CHECKED_LINES = 0


def git(*args):
    return subprocess.run(['git'] + list(args), cwd=ROOT,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          text=True, errors='replace')


def repo_root():
    r = subprocess.run(['git', 'rev-parse', '--show-toplevel'],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        raise RuntimeError('不在 git 仓库中，无法扫描')
    return r.stdout.strip()


def placeholder_value(v):
    v = v.strip().strip('`"\'<>[]()（）')
    if not v:
        return True
    if re.match(r'(?i)^(true|false|null|none|yes|no|\d+)$', v):
        return True
    if re.match(r'(?i)^(\$|\[REDACTED|REDACTED|xxxx|your[_-]|example|placeholder|'
                r'REPLACE|CHANGEME|cs-sk-|sk-xxx|sk-…|cpk-REPLACE|https?://|www\.|/|\.|#|<)', v):
        return True
    if re.match(r'(?i)^sk-\d{1,8}$', v):   # sk-1234 之类的示例/测试值
        return True
    return False


def suspicious_value(v):
    """值是否像真实凭证：占位/示例/纯单词一律不算。"""
    v = v.strip().strip('`"\'<>[]()（）')
    if placeholder_value(v) or len(v) < 6:
        return False
    # 全大写下划线是环境变量名（AI_GATEWAY_INITIAL_ADMIN_PASSWORD / MASTER_KEY …），不是值
    if re.fullmatch(r'[A-Z][A-Z0-9_]{3,}', v):
        return False
    # 纯路径/文件名（data/.auth.json 等）也不是凭证值
    if '/' in v and not re.search(r'\d', v) and re.fullmatch(r'[A-Za-z0-9_./\-]+', v):
        return False
    if re.search(r'\d', v):
        return True
    if re.search(r'[@$/+=_-]', v) and re.search(r'[A-Za-z]', v):
        return True
    return len(v) >= 20


def add(path, source, lineno, rule_id, desc, fix, snippet):
    key = (path, source, lineno, rule_id)
    if key in SEEN:
        return
    SEEN.add(key)
    snippet = snippet.strip()
    if len(snippet) > 140:
        snippet = snippet[:140] + '…'
    FINDINGS.append((path, source, lineno, rule_id, desc, fix, snippet))


def check_filename(path, source):
    if CREDENTIAL_PATH.search(path):
        add(path, source, '-', 'credential-file',
            '凭证类文件被加入版本控制', FIX_FILE, path)


def check_content(path, line, source, lineno=None):
    global CHECKED_LINES
    if path in SELF_EXEMPT:
        return
    CHECKED_LINES += 1
    if BENIGN_LINE.search(line):
        return

    def hit(rule_id, desc, fix, m):
        snippet = line.replace(m.group(0), '<REDACTED>')
        add(path, source, lineno, rule_id, desc, fix, snippet)

    m = INTERNAL_TOKEN.search(line)
    if m:
        hit('internal-token', '内部网关/路由 token（ovgm_/ovgw_/ovr- 前缀）', FIX_OVERRIDE, m)

    m = TOKEN_PREFIX.search(line)
    if m:
        hit('token-prefix', 'API key / 访问 token 前缀', FIX_OVERRIDE, m)

    m = SSHPASS.search(line)
    if m and suspicious_value(m.group(1)):
        hit('sshpass-plain', 'sshpass -p 明文口令', FIX_SSHPASS, m)

    m = REQUIREPASS.search(line)
    if m and suspicious_value(m.group(1)):
        hit('redis-requirepass', 'Redis requirepass 明文口令', FIX_RUNTIME, m)

    m = PASSWORD_HASH.search(line)
    if m:
        hit('password-hash', '密码哈希（bcrypt / htpasswd apr1 / {SHA}）', FIX_REDACT, m)

    m = PRIVATE_KEY.search(line)
    if m:
        hit('private-key', '私钥 PEM 头', FIX_REDACT, m)

    m = BASIC_AUTH.search(line)
    if m and suspicious_value(m.group(1)):
        hit('basic-auth', 'Authorization: Basic 明文', FIX_REDACT, m)

    m = JWT.search(line)
    if m:
        hit('jwt', 'JWT 令牌', FIX_REDACT, m)

    m = URL_CRED.search(line)
    if m:
        user, pwd = m.group(1), m.group(2)
        if not any(x in user + pwd for x in ('<', '>', 'REDACTED', 'xxx', 'your', 'example')) \
                and pwd.lower() not in ('password', 'passwd', 'pass', 'changeme', 'secret') \
                and not placeholder_value(pwd):
            hit('url-credential', 'URL 内嵌用户名/口令', FIX_OVERRIDE, m)

    m = SECRET_ENV.search(line)
    if m:
        key, val = m.group(1), m.group(2)
        if not KEY_DENY_SUFFIX.search(key) and not KEY_DENY_PREFIX.match(key) \
                and key.lower() != "secretname" \
                and suspicious_value(val):
            hit('secret-env-value', '敏感 KEY 被赋了非空值', FIX_OVERRIDE, m)

    m = CN_PASSWORD_QUOTED.search(line)
    if m and suspicious_value(m.group(2)):
        hit('cn-password', '文档里的明文密码（反引号/引号包裹）', FIX_REDACT, m)

    m = CN_PASSWORD_PLAIN.search(line)
    if m and suspicious_value(m.group(2)):
        hit('cn-password', '文档里的明文密码（裸值）', FIX_REDACT, m)


def scan_diff(text, source):
    """解析 unified diff（--unified=0），只检查新增文件名与 '+' 行。"""
    current = None
    for raw in text.splitlines():
        if raw.startswith('+++ '):
            p = raw[4:].strip()
            if p == '/dev/null':
                current = None
            else:
                current = p[2:] if p.startswith('b/') else p
                check_filename(current, source)
            continue
        if raw.startswith('+') and not raw.startswith('+++') and current:
            check_content(current, raw[1:], source)


def scan_commits(commits):
    """逐提交取 diff：必须逐条查，否则「中间提交加过又删掉」的密钥会漏。"""
    for sha in commits:
        d = git('show', '-m', '--format=', '--unified=0', '--no-renames', sha)
        if d.returncode != 0:
            raise RuntimeError('git show %s 失败: %s' % (sha[:10], d.stderr.strip()))
        scan_diff(d.stdout, sha[:10])
    return len(commits)


def rev_list(*args):
    r = git('rev-list', *args)
    if r.returncode != 0:
        raise RuntimeError('git rev-list 失败: %s' % r.stderr.strip())
    return [c for c in r.stdout.split() if c]


def hook_mode():
    updates = []
    for line in sys.stdin.read().splitlines():
        parts = line.split()
        if len(parts) < 4:
            continue
        _lref, lsha, _rref, rsha = parts[:4]
        if re.fullmatch(r'0+', lsha):      # 删除分支，无内容可查
            continue
        updates.append((lsha, rsha))
    if not updates:
        print('[secret-scan] 无待推送提交，跳过', file=sys.stderr)
        return 0

    locals_ = [u[0] for u in updates]
    # remote_sha 全 0 = 新分支；仅保留本地确实存在的对象，避免 rev-list 报错
    remotes = [u[1] for u in updates if not re.fullmatch(r'0+', u[1])]
    remotes = [s for s in remotes if git('cat-file', '-e', s).returncode == 0]

    args = locals_[:]
    if remotes:
        args += ['--not'] + remotes
    commits = rev_list(*args)
    if not commits:
        print('[secret-scan] 待推送提交均为空，跳过', file=sys.stderr)
        return 0
    return finish(scan_commits(commits), '提交')


def range_mode(spec):
    commits = rev_list(spec)
    return finish(scan_commits(commits), '提交')


def staged_mode():
    d = git('diff', '--cached', '--unified=0', '--no-renames')
    if d.returncode != 0:
        raise RuntimeError('git diff --cached 失败: %s' % d.stderr.strip())
    scan_diff(d.stdout, 'staged')
    return finish(1, '暂存区')


def all_mode():
    r = git('ls-files', '-z')
    if r.returncode != 0:
        raise RuntimeError('git ls-files 失败: %s' % r.stderr.strip())
    files = [f for f in r.stdout.split('\0') if f]
    for f in files:
        check_filename(f, 'worktree')
        if f in SELF_EXEMPT:
            continue
        try:
            with open(os.path.join(ROOT, f), encoding='utf-8', errors='ignore') as fh:
                for i, line in enumerate(fh.read().splitlines(), 1):
                    check_content(f, line, 'worktree', i)
        except OSError:
            continue
    return finish(len(files), '文件')


def finish(units, unit_name):
    if not FINDINGS:
        print('[secret-scan] ✅ 检查通过：%d 个%s / %d 行' %
              (units, unit_name, CHECKED_LINES), file=sys.stderr)
        return 0

    print('', file=sys.stderr)
    print('=' * 64, file=sys.stderr)
    print('❌ 推送被拦截：检测到 %d 处疑似真实凭证' % len(FINDINGS), file=sys.stderr)
    print('=' * 64, file=sys.stderr)
    for i, (path, source, lineno, rule_id, desc, fix, snippet) in enumerate(FINDINGS, 1):
        print('[%d] %s  %s  (来源: %s%s)' %
              (i, rule_id, path, source,
               '' if lineno in (None, '-') else ':%s' % lineno), file=sys.stderr)
        print('    原因: %s' % desc, file=sys.stderr)
        print('    内容: %s' % snippet, file=sys.stderr)
        print('    处置: %s' % fix, file=sys.stderr)
        print('', file=sys.stderr)
    print('-' * 64, file=sys.stderr)
    print('修复后重新提交，再执行 git push。', file=sys.stderr)
    print('本检查由 .githooks/pre-push 自动触发；禁止用 --no-verify 绕过。', file=sys.stderr)
    return 1


def main():
    global ROOT
    ROOT = repo_root()
    ap = argparse.ArgumentParser(description='推送前敏感信息扫描')
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument('--hook', action='store_true', help='pre-push：从 stdin 读 ref updates')
    g.add_argument('--all', action='store_true', help='扫当前工作区全部 tracked 文件')
    g.add_argument('--range', metavar='A..B', help='扫指定提交范围')
    g.add_argument('--staged', action='store_true', help='扫暂存区')
    args = ap.parse_args()

    try:
        if args.hook:
            return hook_mode()
        if args.all:
            return all_mode()
        if args.range:
            return range_mode(args.range)
        return staged_mode()
    except Exception as e:
        # fail-closed：扫描器自身出错也不放行
        print('[secret-scan] ❌ 扫描失败（按拦截处理）: %s' % e, file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
