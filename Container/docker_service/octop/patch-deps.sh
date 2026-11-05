#!/usr/bin/env bash
# octop site-packages 启动补丁（幂等，容器每次启动自动重打，swarm recreate 不丢）
# 背景（2026-10-11）：镜像 octop:latest 内包版本错配——
#   1) deepagents 新版 WriteResult/EditResult 已移除 files_update 字段，
#      deepagents_backends 包仍传 files_update=None → write 必 TypeError
#   2) harness_agent._build_s3 优先 deepagents_backends.S3Backend（工具协议：
#      read 返回带行号 str），与 probe/runtime 的 BackendProtocol（ReadResult）
#      不匹配 → probe 报 read content mismatch
#   修复：删多余 kwarg + 跳过 deepagents_backends 分支改用自带 boto3 S3Backend
#   3) harness_agent S3Backend._build_client 硬编码 SigV2 签名；openlist S3 网关
#      （GoFakeS3）对 ListObjectsV2 的 SigV2 校验有 bug（SignatureDoesNotMatch，
#      put/get/delete 的 SigV2 正常）→ UI 文件树 /tree 400 WORKSPACE_OP_UNSUPPORTED。
#      SigV4 全操作实测通过 → 强制 s3v4（2026-10-11）
#   上游包修复并重建镜像后可移除本脚本（同时还原 stack.yml entrypoint）。
set -euo pipefail

DB=/app/.venv/lib/python3.12/site-packages/deepagents_backends/__init__.py
HA=/app/.venv/lib/python3.12/site-packages/harness_agent/backends/__init__.py
S3B=/app/.venv/lib/python3.12/site-packages/harness_agent/backends/s3_backend.py

sed -i 's/, files_update=None)/)/g; s/files_update=None, //g' "$DB"

if ! grep -q 'hotfix: deepagents_backends S3Backend' "$HA"; then
  sed -i 's|^        from deepagents_backends import S3Backend, S3Config|        raise ImportError("hotfix: deepagents_backends S3Backend protocol mismatch - use bundled boto3 S3Backend")\n        from deepagents_backends import S3Backend, S3Config  # noqa: unreachable|' "$HA"
fi

sed -i 's|signature_version="s3"|signature_version="s3v4"|' "$S3B"

# 4) harness_browser.playwright_download：设 PLAYWRIGHT_DOWNLOAD_HOST 后 custom 源独占。
#    原实现 custom/npmmirror/official 三源按 probe TTFB race——官方 CDN 的 307 重定向
#    probe 快会赢 race，但实际大文件下载 0 B/s 卡死（playwright CLI 无超时、不 fallback）。
#    ubuntu 直连 cdn.playwright.dev 实测不可用；npmmirror 实测 3MB/s。
HB=/app/.venv/lib/python3.12/site-packages/harness_browser/playwright_download.py
if ! grep -q 'hotfix: custom source exclusive' "$HB"; then
  sed -i 's|^        seen.add(custom)|        seen.add(custom)\n        return candidates  # hotfix: custom source exclusive (official 307 probe wins race but stalls at 0B/s)|' "$HB"
fi

exec /usr/local/bin/docker-entrypoint.sh "$@"
