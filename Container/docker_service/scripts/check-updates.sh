#!/bin/bash
# Docker 镜像更新检查脚本（只检查不更新，curl 直连 registry API，不会挂死）
# 原理：比对容器本地镜像 digest（RepoDigests）与 registry 最新 manifest digest。
# registry 路由（docker.io 直连超时，走镜像站）：
#   docker.io → docker.1ms.run ；ghcr.io → ghcr.1ms.run ；其余（ghcr.nju.edu.cn 等）直连
# 401 时按 WWW-Authenticate Bearer 流程取匿名 token。
# 有更新 → 推送 Gotify；日志始终写 scripts/update-check.log
# 更新执行用 scripts/maintain.sh（cloudflared 走 reload.sh 滚动重启）
#
# cron: 每日 09:30 运行
# Gotify 应用: docker-update-check (id=2)

set -uo pipefail

cd "$(dirname "$0")/.."
LOG="$PWD/scripts/update-check.log"
. "$(dirname "$0")/.secrets.env"   # 凭证外置（gitignored）：GOTIFY_URL
ACCEPT="application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json"

TS="$(date '+%Y-%m-%d %H:%M:%S')"
UPDATES=()
CHECKED=0
FAILED=0
SEEN=""   # 已查镜像列表（空格分隔，镜像名不含空格）

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"; }

# remote_digest <registry_host> <repo> <tag>
remote_digest() {
  local host="$1" repo="$2" tag="$3" url token hdr
  url="https://${host}/v2/${repo}/manifests/${tag}"
  hdr="$(curl -sI -m 20 -H "Accept: ${ACCEPT}" "$url")"
  if [[ "$(head -1 <<<"$hdr")" == *" 401"* ]]; then
    # 解析 WWW-Authenticate: Bearer realm=...,service=...,scope=...
    local realm service scope params
    realm="$(grep -i '^www-authenticate:' <<<"$hdr" | sed 's/.*realm="\([^"]*\)".*/\1/I')"
    service="$(grep -i '^www-authenticate:' <<<"$hdr" | sed 's/.*service="\([^"]*\)".*/\1/I')"
    scope="repository:${repo}:pull"
    token="$(curl -s -m 20 --get --data-urlencode "service=${service}" --data-urlencode "scope=${scope}" "$realm" | sed 's/.*"token" *: *"\([^"]*\)".*/\1/')"
    [[ -n "$token" ]] || return 1
    hdr="$(curl -sI -m 20 -H "Authorization: Bearer ${token}" -H "Accept: ${ACCEPT}" "$url")"
  fi
  head -1 <<<"$hdr" | grep -q ' 200' || return 1
  grep -i '^docker-content-digest:' <<<"$hdr" | awk '{print $2}' | tr -d '\r'
}

log "---- update check start ----"

while IFS= read -r c; do
  img="$(docker inspect --format '{{.Config.Image}}' "$c" 2>/dev/null)" || continue

  # digest 锁定镜像：有意锁版本，跳过
  if [[ "$img" == *@sha256:* ]]; then
    log "SKIP  $c ($img): digest 锁定"
    continue
  fi
  # 去重：同一镜像多容器只查一次
  case " $SEEN " in *" $img "*) continue ;; esac
  SEEN="$SEEN $img"

  # 本地 digest（RepoDigests 形如 "repo@sha256:..."）
  local_digest="$(docker image inspect --format '{{range .RepoDigests}}{{println .}}{{end}}' "$img" 2>/dev/null | head -1 | sed 's/.*@//')"
  if [[ -z "$local_digest" ]]; then
    log "SKIP  $c ($img): 本地构建镜像，无 RepoDigest"
    continue
  fi

  # 解析 registry host / repo / tag
  name="${img%%@*}"
  tag="latest"
  [[ "$name" == *:* ]] && { tag="${name##*:}"; name="${name%:*}"; }
  first="${name%%/*}"
  if [[ "$first" == *.* || "$first" == *:* ]]; then
    host="$first"; repo="${name#*/}"
  else
    host="docker.io"; repo="${name}"
    [[ "$repo" != */* ]] && repo="library/$repo"
  fi
  # docker.io / ghcr.io 直连不通，走镜像站
  case "$host" in
    docker.io) host="docker.1ms.run" ;;
    ghcr.io)   host="ghcr.1ms.run" ;;
  esac

  rd="$(remote_digest "$host" "$repo" "$tag")"
  if [[ -z "$rd" ]]; then
    log "WARN  $c ($img): $host 查询失败"
    FAILED=$((FAILED+1))
    continue
  fi
  CHECKED=$((CHECKED+1))
  if [[ "$local_digest" != "$rd" ]]; then
    UPDATES+=("$c: $img")
    log "UPDATE $c ($img) -> $rd"
  else
    log "OK    $c ($img)"
  fi
done < <(docker ps --format '{{.Names}}')

if [[ ${#UPDATES[@]} -gt 0 ]]; then
  log "结果: ${#UPDATES[@]} 个容器有可用更新 (checked=$CHECKED failed=$FAILED)"
  TITLE="🐳 Docker 更新: ${#UPDATES[@]} 个容器可更新"
  BODY="$(printf '%s\n' "${UPDATES[@]}")"
  curl -fsS --max-time 15 \
    --data-urlencode "title=${TITLE}" \
    --data-urlencode "message=${BODY}" \
    --data-urlencode "priority=5" \
    "$GOTIFY_URL" >/dev/null 2>&1 || log "ERROR: Gotify 推送失败"
else
  log "结果: 无可用更新 (checked=$CHECKED failed=$FAILED)"
fi
log "---- update check end ----"
