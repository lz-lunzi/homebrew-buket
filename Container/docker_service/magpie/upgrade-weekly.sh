#!/usr/bin/env bash
# Magpie weekly upgrade on ubuntu-home (task node).
# Policy: CHANNEL=stable-like (default) | urgent
# Image tag is always :latest (registry has no usable version tags).
# NEVER print or touch stack.override.yml / MAGPIE_WEB_KEY.
set -euo pipefail

IMAGE="${MAGPIE_IMAGE:-ghcr.nju.edu.cn/yetone/magpie:latest}"
SERVICE="${MAGPIE_SERVICE:-magpie_magpie}"
CHANNEL="${CHANNEL:-stable-like}"
DRY_RUN="${DRY_RUN:-${MAGPIE_UPGRADE_DRY_RUN:-0}}"
PROXY="${HTTPS_PROXY:-${HTTP_PROXY:-http://100.86.160.17:7891}}"
MIN_AGE_DAYS="${MAGPIE_STABLE_MIN_AGE_DAYS:-3}"
PAUSE_FILE="${MAGPIE_PAUSE_FILE:-/home/liu/.config/magpie-upgrade/PAUSE}"
STATE_DIR="${MAGPIE_STATE_DIR:-/home/liu/.config/magpie-upgrade}"
GITHUB_API="${MAGPIE_GITHUB_API:-https://api.github.com/repos/yetone/magpie-releases/releases}"
GITHUB_HTML="${MAGPIE_GITHUB_HTML:-https://github.com/yetone/magpie-releases/releases}"
WAIT_SECS="${MAGPIE_UPDATE_WAIT_SECS:-90}"

mkdir -p "$STATE_DIR"
export HTTPS_PROXY="$PROXY" HTTP_PROXY="$PROXY" https_proxy="$PROXY" http_proxy="$PROXY"

# stderr so $(fetch...) does not swallow logs
log() { printf '%s %s\n' "$(date -Is)" "$*" >&2; }

parse_patch() {
  local s="${1:-}"
  s="${s##*[vV]}"
  s="${s##* }"
  if [[ "$s" =~ ^0\.1\.([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$s" =~ ([0-9]+)$ ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi
  return 1
}

running_cid() {
  docker ps -qf "name=${SERVICE}" | head -1 || true
}

current_version_str() {
  local cid
  cid="$(running_cid)"
  if [[ -z "${cid:-}" ]]; then
    log "ERROR: no running container for ${SERVICE}"
    return 1
  fi
  docker exec "$cid" /magpie --version 2>/dev/null | head -1
}

image_version_str() {
  docker run --rm --entrypoint /magpie "$IMAGE" --version 2>/dev/null | head -1
}

pick_from_api_json() {
  local cutoff="$1"
  CUTOFF="$cutoff" python3 -c '
import json,os,sys
cutoff=os.environ["CUTOFF"]
raw=sys.stdin.read()
try:
  data=json.loads(raw)
except Exception:
  sys.exit(1)
if not isinstance(data, list):
  sys.exit(1)
for r in data:
  if r.get("draft") or r.get("prerelease"):
    continue
  pub=r.get("published_at") or ""
  if pub and pub <= cutoff:
    t=r.get("tag_name") or ""
    if t:
      print(t)
      sys.exit(0)
sys.exit(1)
'
}

# GitHub releases HTML: tag link appears BEFORE relative-time datetime.
# Print tag\tpublished_at lines (page order ≈ newest first).
parse_html_releases() {
  python3 -c '
import re,sys
html=sys.stdin.read()
seen=set()
for m in re.finditer(r"/yetone/magpie-releases/releases/tag/(v?0\.1\.\d+)", html):
  tag=m.group(1)
  if not tag.startswith("v"):
    tag="v"+tag
  if tag in seen:
    continue
  chunk=html[m.end():m.end()+20000]
  dm=re.search(r"datetime=\"([0-9T:Z-]+)\"", chunk)
  if not dm:
    continue
  seen.add(tag)
  print(f"{tag}\t{dm.group(1)}")
'
}

pick_aged_from_lines() {
  local cutoff="$1"
  CUTOFF="$cutoff" python3 -c '
import os,sys
cutoff=os.environ["CUTOFF"]
for line in sys.stdin:
  line=line.strip()
  if not line:
    continue
  parts=line.split("\t",1)
  if len(parts)!=2:
    continue
  tag,pub=parts
  if pub <= cutoff:
    print(tag)
    sys.exit(0)
sys.exit(1)
'
}

fetch_via_api() {
  local cutoff="$1" page=1 max_pages=8 json
  while (( page <= max_pages )); do
    json="$(curl -fsSL --max-time 60 \
      -H 'Accept: application/vnd.github+json' \
      -H 'User-Agent: magpie-upgrade-weekly' \
      "${GITHUB_API}?per_page=100&page=${page}" 2>/dev/null || true)"
    if [[ -z "${json:-}" ]]; then
      return 1
    fi
    if [[ "${json}" == "[]" ]]; then
      return 1
    fi
    if ! python3 -c 'import json,sys; d=json.load(sys.stdin); assert isinstance(d,list)' <<<"$json" 2>/dev/null; then
      return 1
    fi
    if pick_from_api_json "$cutoff" <<<"$json"; then
      return 0
    fi
    sleep 0.5
    ((page++)) || true
  done
  return 1
}

html_page_lines() {
  local page="$1" html lines
  html="$(curl -fsSL --max-time 60 -A 'magpie-upgrade-weekly' \
    "${GITHUB_HTML}?page=${page}" 2>/dev/null || true)"
  [[ -z "${html:-}" ]] && return 1
  lines="$(parse_html_releases <<<"$html" || true)"
  [[ -z "${lines:-}" ]] && return 1
  printf '%s\n' "$lines"
}

# Return 0 if any release on stdin is aged (pub <= cutoff)
page_has_aged() {
  local cutoff="$1"
  CUTOFF="$cutoff" python3 -c '
import os,sys
cutoff=os.environ["CUTOFF"]
for line in sys.stdin:
  line=line.strip()
  if not line: continue
  parts=line.split("\t",1)
  if len(parts)!=2: continue
  if parts[1] <= cutoff:
    sys.exit(0)
sys.exit(1)
'
}

fetch_via_html() {
  local cutoff="$1" max_pages=80 lo hi mid page lines tag
  # Binary-search the first page that contains an aged release (~10 tags/page).
  lo=1; hi=$max_pages
  local first_aged_page=""
  while (( lo <= hi )); do
    mid=$(( (lo + hi) / 2 ))
    if ! lines="$(html_page_lines "$mid")"; then
      # empty/error near the end — search lower
      hi=$(( mid - 1 ))
      sleep 0.2
      continue
    fi
    if page_has_aged "$cutoff" <<<"$lines"; then
      first_aged_page=$mid
      hi=$(( mid - 1 ))
    else
      lo=$(( mid + 1 ))
    fi
    sleep 0.2
  done
  if [[ -z "${first_aged_page:-}" ]]; then
    return 1
  fi
  # Newest aged is the first aged row on that page (page ordered newest-first).
  lines="$(html_page_lines "$first_aged_page")" || return 1
  tag="$(pick_aged_from_lines "$cutoff" <<<"$lines")" || return 1
  echo "$tag"
  return 0
}

fetch_stable_like_tag() {
  local cutoff tag
  cutoff="$(date -u -d "${MIN_AGE_DAYS} days ago" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null \
    || date -u -v-"${MIN_AGE_DAYS}"d +%Y-%m-%dT%H:%M:%SZ)"

  if tag="$(fetch_via_api "$cutoff")"; then
    echo "$tag"
    return 0
  fi
  log "WARN: GitHub API unavailable/rate-limited; falling back to HTML releases pages"
  if tag="$(fetch_via_html "$cutoff")"; then
    echo "$tag"
    return 0
  fi
  return 1
}

if [[ -f "$PAUSE_FILE" ]]; then
  log "SKIP: pause file present at $PAUSE_FILE"
  exit 0
fi

log "start channel=${CHANNEL} dry_run=${DRY_RUN} image=${IMAGE} service=${SERVICE}"

cur_str="$(current_version_str)" || exit 1
cur_n="$(parse_patch "$cur_str")" || { log "ERROR: cannot parse current version: $cur_str"; exit 1; }
log "current_running=${cur_str} patch=${cur_n}"

candidate_tag=""
candidate_n=""
if [[ "$CHANNEL" == "stable-like" ]]; then
  if ! candidate_tag="$(fetch_stable_like_tag)"; then
    log "ERROR: failed to resolve stable-like candidate from GitHub releases"
    exit 1
  fi
  candidate_n="$(parse_patch "$candidate_tag")" || { log "ERROR: cannot parse candidate tag: $candidate_tag"; exit 1; }
  log "stable-like_candidate=${candidate_tag} patch=${candidate_n} (published>=${MIN_AGE_DAYS}d ago)"
  if (( candidate_n <= cur_n )); then
    log "SKIP: never downgrade/equal (candidate ${candidate_n} <= current ${cur_n})"
    exit 0
  fi
elif [[ "$CHANNEL" == "urgent" ]]; then
  log "urgent: ignore 3-day gate; will pull :latest if newer than current"
else
  log "ERROR: unknown CHANNEL=${CHANNEL} (use stable-like|urgent)"
  exit 1
fi

if [[ "$DRY_RUN" == "1" ]]; then
  log "DRY_RUN=1 plan: docker pull ${IMAGE} on this node; if new patch > ${cur_n} then docker service update --force --image ${IMAGE} ${SERVICE}"
  if [[ "$CHANNEL" == "stable-like" ]]; then
    log "DRY_RUN note: registry has no version tags; pull may land newer than candidate ${candidate_tag} (best-effort Stable)"
  fi
  exit 0
fi

log "pulling ${IMAGE} on $(hostname) ..."
if ! docker pull "$IMAGE"; then
  log "ERROR: docker pull failed"
  exit 1
fi

new_str="$(image_version_str)" || { log "ERROR: cannot read version from pulled image"; exit 1; }
new_n="$(parse_patch "$new_str")" || { log "ERROR: cannot parse pulled version: $new_str"; exit 1; }
log "pulled_image_version=${new_str} patch=${new_n}"

if (( new_n <= cur_n )); then
  log "ERROR: mirror stale or no upgrade (pulled ${new_n} <= current ${cur_n}); candidate was ${candidate_tag:-n/a}"
  exit 1
fi

if [[ "$CHANNEL" == "stable-like" ]] && (( new_n < candidate_n )); then
  log "WARN: pulled ${new_n} < candidate ${candidate_n}; still newer than current — proceeding (best-effort)"
fi

log "updating service ${SERVICE} -> ${IMAGE} (force)"
docker service update --force --image "$IMAGE" "$SERVICE"
log "waiting up to ${WAIT_SECS}s for Running ..."
deadline=$((SECONDS + WAIT_SECS))
ok=0
st=""
while (( SECONDS < deadline )); do
  st="$(docker service ps "$SERVICE" --format '{{.CurrentState}} {{.DesiredState}}' 2>/dev/null | head -1 || true)"
  if [[ "$st" == Running* ]]; then
    ok=1
    break
  fi
  sleep 3
done
if (( ok != 1 )); then
  log "WARN: service not clearly Running after wait; last_ps=${st:-unknown}"
fi

sleep 2
post_str="$(current_version_str || true)"
log "post_update_running=${post_str:-unknown}"
log "done"
exit 0
