#!/usr/bin/env bash
# k3s + jfs-ol 本地缓存验证驱动（Mac 侧运行，经 ssh 操作 ubuntu-1）
#
# 用法: verify.sh <stage>
#   preflight    预检（k3s/jfs/swarm/磁盘/P0 端口）
#   deploy       建 jfs 目录 + apply 核心清单（nginx over jfs-ol）+ NodePort 可达
#   safety       数据一致性复测（2026-10-12 缓存读损坏 bug）：整文件/窗口重复读 + 扰动交错 + 三方 md5
#   persistence  删 pod 重建，数据持久性
#   inpod        privileged FUSE-in-pod（swarm 做不到的能力）+ 双向写读
#   speed        冷读(经 inpod 无缓存挂载)/热读(宿主缓存挂载)/本地盘基线 + 写路径
#   heal         kill 1 自愈；重挂测试打印 sudo 命令并退出（heal-post 承接）
#   heal-post    重挂后：pod 免干预自愈 + swarm 看门狗重建回归 + 数据完好
#   summary      汇总实测数字
#   clean        删验证 namespace 与测试数据（k3s 本体保留）
#
# 依赖: ssh 免密 $NODE；节点 kubectl 免 sudo（install.sh 已配 kubeconfig）
set -uo pipefail

NODE="${K3S_VERIFY_NODE:-zhangliu@100.82.246.114}"
NS="k3s-verify"
JDIR="/docker-data/jfs-ol/k3s-verify"     # jfs-ol 上的验证数据面
LDIR="/docker-data/k3s-verify-local"      # 节点本地盘对照/基准目录
PORT=30080
SVC_URL="http://100.82.246.114:$PORT"
DIR="$(cd "$(dirname "$0")" && pwd)"
BASE="${TMPDIR:-/tmp}/k3s-verify"; mkdir -p "$BASE"
MD5S="$BASE/md5-baseline.txt"
RES="$BASE/results.env"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ✅ $*"; }
bad() { FAIL=$((FAIL+1)); echo "  ❌ $*"; }
n()  { ssh -o ConnectTimeout=8 "$NODE" "$@"; }
kp() { n "kubectl -n $NS $*"; }
res() { echo "$1=$2" >> "$RES"; }

pod_ready() { kp get pod -l "$1" -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>/dev/null; }
pod_restarts() { kp get pod -l "$1" -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}' 2>/dev/null; }
wait_ready() { # $1=selector $2=timeout_s
  local dl=$((SECONDS + $2))
  while [ $SECONDS -lt "$dl" ]; do
    [ "$(pod_ready "$1")" = "True" ] && return 0
    sleep 5
  done
  return 1
}
apply() { ssh -o ConnectTimeout=8 "$NODE" "kubectl apply -f -" < "$DIR/manifests/$1"; }
md5_pod() { # $1=file → pod 内 md5（走 jfs）
  n "kubectl -n $NS exec deploy/jfs-verify -- md5sum $1" 2>/dev/null | awk '{print $1}'
}
md5_pod_win() { # $1=file 窗口读（skip 7M count 1M）
  n "kubectl -n $NS exec deploy/jfs-verify -- sh -c 'dd if=$1 bs=1M skip=7 count=1 2>/dev/null | md5sum'" 2>/dev/null | awk '{print $1}'
}
md5_host() { n "md5sum $JDIR/data/$(basename "$1")" 2>/dev/null | awk '{print $1}'; }
md5_http() { curl -s --max-time 300 "$SVC_URL/data/$(basename "$1")" | md5; }
stats_hits() { n "awk '\$1==\"juicefs_blockcache_hits\"{print \$2}' /docker-data/jfs-ol/.stats 2>/dev/null"; }
staging_count() { n "find /docker-data/jfs-cache -path '*rawstaging*' -type f 2>/dev/null | wc -l" | tr -d ' '; }
mount_id() { n "findmnt -n -o ID /docker-data/jfs-ol 2>/dev/null" | tr -d ' '; }
swarm_zero() { n "docker service ls --format '{{.Replicas}}' 2>/dev/null | grep -c '^0/'" | tr -d ' '; }
p0_curl() { # $1=port
  n "curl -sm5 -o /dev/null -w '%{http_code}' http://127.0.0.1:$1/ 2>/dev/null || echo 000"
}
dd_speed_pod() { # $1=if $2=of(pod 内路径) $3=额外 dd 参数
  n "kubectl -n $NS exec deploy/jfs-verify -- sh -c 'dd if=$1 of=$2 bs=4M $3 2>&1 | tail -1'" 2>/dev/null |
    grep -oE '[0-9.]+ ?[kKMG]?B/s' | tail -1
}

# ---------- stages ----------

stage_preflight() {
  echo "== preflight =="
  [ "$(n 'systemctl is-active juicefs-ol-mount' 2>/dev/null)" = "active" ] \
    && ok "juicefs-ol-mount active" || bad "jfs-ol FUSE 未挂载"
  k3s_ver=$(n 'k3s --version 2>/dev/null | head -1')
  [ -n "$k3s_ver" ] && ok "k3s 已安装: $k3s_ver" || { bad "k3s 未安装（先跑 install.sh）"; return; }
  nr=$(n "kubectl get nodes -o jsonpath='{.items[0].status.conditions[?(@.type==\"Ready\")].status}'" 2>/dev/null)
  [ "$nr" = "True" ] && ok "k3s 节点 Ready" || bad "k3s 节点未 Ready"
  n "mkdir -p $LDIR" 2>/dev/null && ok "$LDIR 可建（zhangliu 本地盘对照目录）" || bad "$LDIR 创建失败"
  z=$(swarm_zero); [ "$z" = "0" ] && ok "swarm 无 0/N 服务" || bad "swarm 有 $z 个 0/N 服务"
  c1=$(p0_curl 4001); c2=$(p0_curl 20131)
  [ "$c1" != "000" ] && ok "P0 ai-gateway 4001 → $c1" || bad "ai-gateway 4001 不可达"
  [ "$c2" != "000" ] && ok "P0 9router 20131 → $c2" || bad "9router 20131 不可达"
  stats_hits | grep -q . && ok "jfs .stats 可读（blockcache 基线: $(stats_hits)）" || bad ".stats 不可读（缓存证据链缺一环）"
  echo "（结果仅提示，不记 PASS/FAIL）"
}

stage_deploy() {
  echo "== deploy =="
  n "mkdir -p $JDIR $LDIR" && ok "验证目录已建（jfs + 本地盘）" || { bad "建目录失败"; return; }
  apply 00-namespace.yaml >/dev/null && apply 10-core.yaml >/dev/null \
    && ok "manifests 已 apply（00 + 10-core）" || { bad "apply 失败"; return; }
  if wait_ready app=jfs-verify 180; then ok "jfs-verify pod Ready"; else bad "jfs-verify 3 分钟未 Ready"; kp describe pod -l app=jfs-verify | tail -20; return; fi
  h=$(curl -s --max-time 30 "$SVC_URL/healthz")
  [ "$h" = "ok" ] && ok "Mac → NodePort $PORT healthz = ok" || bad "NodePort healthz 异常: '$h'"
  n "dd if=/dev/urandom of=$LDIR/bench-local.bin bs=1M count=8 2>/dev/null" && ok "本地盘基线文件 8MB 已备"
}

stage_safety() {
  echo "== safety: md5 一致性复测（缓存 bug 定向）=="
  local base
  base=$(n "kubectl -n $NS exec deploy/jfs-verify -- sh -c 'dd if=/dev/urandom of=/srv/jfs/data/safety.bin bs=1M count=32 2>/dev/null; md5sum /srv/jfs/data/safety.bin'" 2>/dev/null | awk '{print $1}')
  [ -n "$base" ] && ok "写入 safety.bin 32MB 基准 md5=$base" || { bad "基准写入失败"; return; }
  echo "$base  safety.bin" > "$MD5S"
  n "echo '$base  safety.bin' > $LDIR/manifest.txt"

  local h0; h0=$(stats_hits)

  # T1 整文件读 ×10（pod 内）
  local f=0 i got
  for i in $(seq 1 10); do
    got=$(md5_pod /srv/jfs/data/safety.bin)
    [ "$got" = "$base" ] || { f=$((f+1)); echo "    第${i}次整文件读 md5=$got"; }
  done
  [ "$f" = "0" ] && ok "T1 整文件读 ×10 全部一致" || bad "T1 整文件读 $f/10 次不一致 ← 缓存读损坏征兆"

  # T2 固定窗口读 ×10 + 宿主对照（窗口=第 7 MiB）
  local wbase wfail=0
  wbase=$(md5_pod_win /srv/jfs/data/safety.bin)
  for i in $(seq 1 9); do
    got=$(md5_pod_win /srv/jfs/data/safety.bin)
    [ "$got" = "$wbase" ] || { wfail=$((wfail+1)); echo "    第${i}次窗口读 md5=$got"; }
  done
  # 第 10 次：宿主直读窗口对照（不经 pod，验宿主同一 FUSE 缓存路径）
  whost=$(n "dd if=$JDIR/data/safety.bin bs=1M skip=7 count=1 2>/dev/null | md5sum" 2>/dev/null | awk '{print $1}')
  [ "$whost" = "$wbase" ] || { wfail=$((wfail+1)); echo "    宿主窗口读 md5=$whost"; }
  [ "$wfail" = "0" ] && ok "T2 窗口读 ×10 一致（窗口 md5=${wbase}）" || bad "T2 窗口读 $wfail 次不一致"

  # T3 扰动交错：写 8MB×4 与窗口回读交替（压 max-uploads/staging/缓存替换路径）
  local pf=0
  for i in 1 2 3 4; do
    n "kubectl -n $NS exec deploy/jfs-verify -- dd if=/dev/urandom of=/srv/jfs/data/perturb_$i.bin bs=1M count=8 2>/dev/null" >/dev/null
    got=$(md5_pod_win /srv/jfs/data/safety.bin)
    [ "$got" = "$wbase" ] || { pf=$((pf+1)); echo "    扰动第${i}轮后窗口读 md5=$got"; }
  done
  got=$(md5_pod /srv/jfs/data/safety.bin)
  [ "$got" = "$base" ] || { pf=$((pf+1)); echo "    扰动后整文件读 md5=$got"; }
  [ "$pf" = "0" ] && ok "T3 写扰动交错 ×4 后读仍一致" || bad "T3 扰动后 $pf 处不一致 ← 缓存 bug 复现嫌疑"
  n "kubectl -n $NS exec deploy/jfs-verify -- sh -c 'rm -f /srv/jfs/data/perturb_*.bin'" >/dev/null

  # T4 三方对照：Mac 经 HTTP / 宿主直读 / pod 内
  local mh mhst
  mh=$(md5_http /srv/jfs/data/safety.bin)
  [ "$mh" = "$base" ] && ok "T4a Mac HTTP 全量读 md5 一致" || bad "T4a HTTP md5=$mh ≠ 基准"
  mh=$(md5_host /srv/jfs/data/safety.bin)
  [ "$mh" = "$base" ] && ok "T4b 宿主直读 md5 一致" || bad "T4b 宿主 md5=$mh ≠ 基准"
  mhst=$(curl -s --max-time 60 -r 7340032-8388607 "$SVC_URL/data/safety.bin" | md5)
  [ "$mhst" = "$wbase" ] && ok "T4c HTTP Range 窗口读与窗口基准一致" || bad "T4c HTTP 窗口 md5=$mhst ≠ 窗口基准"

  # T5 缓存命中证据：.stats blockcache_hits 必有增长
  local h1; h1=$(stats_hits)
  if [ -n "$h0" ] && [ -n "$h1" ] && [ "$((h1 - h0))" -gt 0 ] 2>/dev/null; then
    ok "T5 blockcache_hits $h0 → ${h1}（读确实走了缓存）"; res safety_cache_hits_delta=$((h1 - h0))
  else
    bad "T5 blockcache_hits 无增长（$h0 → $h1），热读证据链断裂"
  fi
  res safety_base_md5="$base"
}

stage_persistence() {
  echo "== persistence: pod 重建数据持久 =="
  local base; base=$(awk '$2=="safety.bin"{print $1}' "$MD5S")
  local r0; r0=$(pod_restarts app=jfs-verify)
  kp delete pod -l app=jfs-verify --wait=false >/dev/null 2>&1
  if wait_ready app=jfs-verify 150; then ok "新 pod Ready"; else bad "新 pod 150s 未 Ready"; return; fi
  local got; got=$(md5_pod /srv/jfs/data/safety.bin)
  [ "$got" = "$base" ] && ok "重建后 pod 内 md5 一致" || bad "重建后 md5=$got ≠ 基准"
  got=$(md5_host /srv/jfs/data/safety.bin)
  [ "$got" = "$base" ] && ok "宿主侧 md5 一致" || bad "宿主侧 md5=$got ≠ 基准"
  echo "（restartCount $r0 → $(pod_restarts app=jfs-verify)，deployment Recreate 语义正常）"
}

stage_inpod() {
  echo "== inpod: privileged FUSE 挂载进编排（swarm 做不到）=="
  apply 20-fuse-inpod.yaml >/dev/null && ok "20-fuse-inpod 已 apply" || { bad "apply 失败"; return; }
  if wait_ready app=jfs-inpod 240; then ok "jfs-inpod pod Ready（FUSE 挂载成功）"; else
    bad "jfs-inpod 4 分钟未 Ready"; n "kubectl -n $NS logs deploy/jfs-inpod --tail=20" 2>/dev/null; return; fi

  # pod 内写 8MB（无 writeback → 同步上传），记录同步写吞吐
  local out md5w spd
  out=$(n "kubectl -n $NS exec deploy/jfs-inpod -- sh -c 'dd if=/dev/urandom of=/mnt/jfs/k3s-verify/data/inpod.bin bs=1M count=8 2>&1 | tail -1; md5sum /mnt/jfs/k3s-verify/data/inpod.bin'" 2>/dev/null)
  md5w=$(echo "$out" | awk '/^[0-9a-f]{32}/{print $1}')
  spd=$(echo "$out" | grep -oE '[0-9.]+ ?[kKMG]?B/s' | tail -1)
  [ -n "$md5w" ] && ok "inpod 写 8MB 成功（同步上传吞吐 ${spd}）" || { bad "inpod 写失败"; return; }
  res inpod_sync_write="$spd"

  # 主挂载（宿主/带缓存）读回比对
  local tries=0 got
  while :; do
    got=$(md5_pod /srv/jfs/data/inpod.bin)
    [ "$got" = "$md5w" ] && break
    tries=$((tries+1)); [ $tries -ge 12 ] && { bad "主挂载读 inpod.bin 一直不一致（got=$got）"; return; }
    sleep 10
  done
  ok "跨挂载读回一致（inpod 写 → 宿主缓存挂载读）"

  # 反向：宿主挂载写 8MB，等 staging 排空后 inpod 读回
  out=$(n "kubectl -n $NS exec deploy/jfs-verify -- sh -c 'dd if=/dev/urandom of=/srv/jfs/data/rev.bin bs=1M count=8 2>/dev/null; md5sum /srv/jfs/data/rev.bin'" 2>/dev/null | awk '{print $1}')
  [ -n "$out" ] && ok "主挂载写 rev.bin 8MB（writeback staging 吸收）" || { bad "rev.bin 写失败"; return; }
  local s0 s1 dw=0
  s0=$(staging_count)
  while :; do
    s1=$(staging_count)
    [ -n "$s1" ] && [ "$s1" -le "$s0" ] 2>/dev/null && break
    dw=$((dw+1)); [ $dw -ge 40 ] && { echo "    ⚠️ staging 10 分钟未回落到基线（$s1 > $s0），继续尝试读"; break; }
    sleep 15
  done
  tries=0
  while :; do
    got=$(n "kubectl -n $NS exec deploy/jfs-inpod -- md5sum /mnt/jfs/k3s-verify/data/rev.bin" 2>/dev/null | awk '{print $1}')
    [ "$got" = "$out" ] && { ok "反向跨挂载读回一致（宿主写 → inpod 云端读）"; break; }
    tries=$((tries+1))
    if [ $tries -ge 30 ]; then bad "inpod 读 rev.bin 不一致（got=${got}）— staged 块跨挂载 I/O error 嫌疑"; return; fi
    sleep 15
  done
}

stage_speed() {
  echo "== speed: 冷读/热读/本地盘基线 =="
  # 写路径（writeback staging）
  local sp
  sp=$(dd_speed_pod /dev/urandom /srv/jfs/data/bench.bin "")
  [ -n "$sp" ] && echo "  jfs 写（writeback→staging）: $sp" || bad "bench.bin 写失败"
  res speed_write_wb="$sp"
  sp=$(dd_speed_pod /dev/urandom /srv/jfs/data/fsync.bin "conv=fsync")
  echo "  jfs 写（conv=fsync）: ${sp:-N/A}"; res speed_write_fsync="$sp"
  sp=$(dd_speed_pod /dev/urandom /srv/local/bench-local.bin "")
  echo "  本地盘写基线: ${sp:-N/A}"; res speed_write_local="$sp"

  # staging 排空等待（为冷读扫清 staged 干扰）
  local s0 s1 dw=0
  s0=$(staging_count)
  echo "  等待 staging 排空（基线 $s0）..."
  while :; do
    s1=$(staging_count)
    [ -n "$s1" ] && [ "$s1" -le "$s0" ] 2>/dev/null && { ok "staging 回落基线（$s1 ≤ ${s0}）"; break; }
    dw=$((dw+1)); [ $dw -ge 40 ] && { echo "    ⚠️ 10 分钟未排空（${s1}），冷读可能偏乐观"; break; }
    sleep 15
  done

  # 冷读：inpod 挂载首读 cold.bin（无缓存路径）
  n "kubectl -n $NS exec deploy/jfs-verify -- dd if=/dev/urandom of=/srv/jfs/data/cold.bin bs=1M count=8 2>/dev/null" >/dev/null
  local cold tries=0
  while :; do
    cold=$(n "kubectl -n $NS exec deploy/jfs-inpod -- sh -c 'dd if=/mnt/jfs/k3s-verify/data/cold.bin of=/dev/null bs=4M 2>&1 | tail -1'" 2>/dev/null |
      grep -oE '[0-9.]+ ?[kKMG]?B/s' | tail -1)
    [ -n "$cold" ] && break
    tries=$((tries+1)); [ $tries -ge 30 ] && { bad "inpod 冷读一直失败（staged 块未上传完？）"; break; }
    sleep 15
  done
  [ -n "$cold" ] && ok "冷读（inpod 无缓存挂载）: $cold" || true
  res speed_cold="$cold"
  local cold2
  cold2=$(n "kubectl -n $NS exec deploy/jfs-inpod -- sh -c 'dd if=/mnt/jfs/k3s-verify/data/cold.bin of=/dev/null bs=4M 2>&1 | tail -1'" 2>/dev/null |
    grep -oE '[0-9.]+ ?[kKMG]?B/s' | tail -1)
  echo "  冷读复测（看 inpod 是否偷偷缓存）: ${cold2:-N/A}"; res speed_cold_2nd="$cold2"

  # 热读：宿主缓存挂载 ×3 取中位
  local h1="" h2="" h3="" tmp
  for i in 1 2 3; do
    tmp=$(dd_speed_pod /srv/jfs/data/bench.bin /dev/null "")
    [ $i = 1 ] && h1=$tmp; [ $i = 2 ] && h2=$tmp; [ $i = 3 ] && h3=$tmp
  done
  echo "  热读（宿主缓存挂载）×3: $h1 / $h2 / $h3"
  res speed_hot="$h1|$h2|$h3"

  # 本地盘读基线
  sp=$(dd_speed_pod /srv/local/bench-local.bin /dev/null "")
  echo "  本地盘读基线: ${sp:-N/A}"; res speed_read_local="$sp"

  # 缓存命中证据
  local hh; hh=$(stats_hits)
  echo "  blockcache_hits 当前: ${hh:-N/A}"
  res stats_hits_final="$hh"
}

stage_heal() {
  echo "== heal-a: kill 1 自愈 =="
  kp exec deploy/jfs-verify -- kill 1 >/dev/null 2>&1 || true
  local t0=$SECONDS
  if wait_ready app=jfs-verify 120; then
    ok "kill 1 → 容器自动重启并 Ready（$((SECONDS - t0))s）"; res heal_kill1_s=$((SECONDS - t0))
  else
    bad "kill 1 后 2 分钟未恢复"
  fi

  echo ""
  echo "== heal-b: FUSE 重挂自愈（需 sudo，分两步执行）=="
  res mount_id_before="$(mount_id)"
  echo "  第 1 步（当前终端执行）:"
  echo "    ssh -t $NODE 'sudo systemctl restart juicefs-ol-mount'"
  echo "  第 2 步: $0 heal-post"
  echo "  （重挂会让 Mac cron 看门狗自动重建 29 个 bind jfs-ol 的 swarm 服务，约 1-3 分钟）"
}

stage_heal_post() {
  echo "== heal-post: 重挂后免干预自愈 =="
  local mid_before; mid_before=$(sed -n 's/^mount_id_before=//p' "$RES" 2>/dev/null)
  local mid_now; mid_now="$(mount_id)"
  [ -n "$mid_now" ] && [ "$mid_now" != "$mid_before" ] \
    && ok "挂载 ID 已变（$mid_before → ${mid_now}，重挂生效）" \
    || bad "挂载 ID 未变（${mid_now}）——还没执行重挂？"

  # jfs-verify pod 免干预自愈（不 apply 不 delete，只等 kubelet 探针重启）
  local t0=$SECONDS r0; r0=$(pod_restarts app=jfs-verify)
  echo "  等待 jfs-verify 探针失败→容器重启→重新 bind（restartCount $r0 →）..."
  if wait_ready app=jfs-verify 600; then
    ok "jfs-verify 免干预恢复 Ready（$((SECONDS - t0))s，restartCount → $(pod_restarts app=jfs-verify)）"
    res heal_remount_s=$((SECONDS - t0))
  else
    bad "jfs-verify 10 分钟未自愈"
  fi

  # 数据完好
  local base got; base=$(awk '$2=="safety.bin"{print $1}' "$MD5S")
  got=$(md5_pod /srv/jfs/data/safety.bin)
  [ "$got" = "$base" ] && ok "重挂后数据 md5 一致" || bad "重挂后 md5=$got ≠ 基准"

  # swarm 看门狗重建回归
  local z w=0
  while :; do
    z=$(swarm_zero)
    [ "$z" = "0" ] && { ok "swarm 依赖服务全部重建完成（无 0/N）"; break; }
    w=$((w+1)); [ $w -ge 32 ] && { bad "8 分钟后 swarm 仍有 $z 个 0/N（看门狗异常？跑 juicefs/rebuild-dependents.sh run）"; break; }
    sleep 15
  done

  # P0 + NodePort
  local c; c=$(p0_curl 4001)
  [ "$c" != "000" ] && ok "P0 ai-gateway 4001 → $c" || bad "ai-gateway 不可达"
  c=$(p0_curl 20131)
  [ "$c" != "000" ] && ok "P0 9router 20131 → $c" || bad "9router 不可达"
  c=$(curl -s --max-time 30 "$SVC_URL/healthz")
  [ "$c" = "ok" ] && ok "NodePort healthz = ok" || bad "NodePort 异常: '$c'"

  # inpod 副作用观察
  local ip; ip=$(pod_ready app=jfs-inpod)
  echo "  （jfs-inpod pod Ready=${ip}——其 FUSE 会话独立于宿主挂载，预期不受影响）"
}

stage_summary() {
  echo "== summary =="
  echo "节点: $NODE   namespace: $NS   NodePort: $PORT"
  echo ""
  if [ -f "$RES" ]; then
    echo "--- 实测数字 ---"
    sed 's/^/  /' "$RES"
  fi
  echo ""
  echo " 结论要点："
  echo "  1) safety 全绿 = jfs-ol 带缓存挂载在本机（单宿主）读稳定，2026-10-12 损坏 bug 未复现"
  echo "  2) inpod 通过 = FUSE 挂载可进 k3s 编排（privileged），swarm 的两条死结解除其一"
  echo "  3) heal-post 通过 = 重挂后 pod 免干预自愈，Mac cron 看门狗对 k3s 负载非必需"
  echo "  4) speed 数字见上（冷读 vs 热读 vs 本地盘），对照 juicefs/README 基线 0.16MB/s"
}

stage_clean() {
  echo "== clean =="
  kp delete namespace "$NS" --wait=false --ignore-not-found=true >/dev/null 2>&1 && ok "namespace $NS 删除中"
  n "rm -rf $JDIR $LDIR" && ok "测试数据已删（jfs + 本地盘）"
  echo "  k3s 本体保留（常驻，用户拍板）；如需清场: sudo bash uninstall.sh"
}

# ---------- main ----------
STAGE="${1:-}"
case "$STAGE" in
  preflight) stage_preflight ;;
  deploy) stage_deploy ;;
  safety) stage_safety ;;
  persistence) stage_persistence ;;
  inpod) stage_inpod ;;
  speed) stage_speed ;;
  heal) stage_heal ;;
  heal-post) stage_heal_post ;;
  summary) stage_summary ;;
  clean) stage_clean ;;
  all)
    for s in preflight deploy safety persistence inpod speed heal; do
      stage_$s || true
      echo ""
    done
    stage_summary
    ;;
  *) echo "用法: $0 <preflight|deploy|safety|persistence|inpod|speed|heal|heal-post|summary|clean|all>"; exit 1 ;;
esac
echo ""
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" = "0" ] || exit 1
