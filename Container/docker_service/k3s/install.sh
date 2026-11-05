#!/usr/bin/env bash
# k3s 安装（ubuntu-1 专用，root 运行）：sudo bash k3s-install.sh
# 单节点 k3s 与 swarm 共存；不碰 docker/1Panel/云 flannel 之外的任何既有配置。
# 仓库真相源 = k3s/ 目录；本文件由 Mac 侧上传 /tmp 运行，节点不留仓库副本。
set -euo pipefail

NODE_IP="100.82.246.114"
IMAGES=("busybox:1.36" "nginx:1.27-alpine" "juicedata/juicefs:v1.4.1")
MIRROR_CANDIDATES=("https://docker.1panel.live" "https://docker.1ms.run" "https://dockerproxy.net")

log() { echo "[k3s-install $(date +%H:%M:%S)] $*"; }
die() { echo "[k3s-install][FATAL] $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "请以 root 运行：sudo bash $0"

# ---------- 0. 预检 ----------
log "预检..."
systemctl is-active --quiet juicefs-ol-mount || die "juicefs-ol-mount 未运行，先恢复 FUSE 挂载"
command -v docker >/dev/null || die "docker 缺失"
for p in 6443 10250 2379 2380 10247; do
  ss -lntH "sport = :$p" | grep -q . && die "TCP $p 已被占用"
done
ss -lunH 'sport = :8472' | grep -q . && die "UDP 8472 已被占用"
ip route | grep -qE '10\.42\.|10\.43\.' && die "10.42/10.43 网段已被占用（flannel CIDR 冲突）"
avail_g=$(df -BG --output=avail / | tail -1 | tr -dc 0-9)
[ "$avail_g" -ge 20 ] || die "根盘仅剩 ${avail_g}G（< 20G）"
log "预检通过（端口空闲 / CIDR 无冲突 / 磁盘 ${avail_g}G / jfs-ol active）"

# ---------- 1. 备份现有 kubectl（k3s 会用 symlink 覆盖它） ----------
if [ -f /usr/local/bin/kubectl ] && [ ! -L /usr/local/bin/kubectl ]; then
  cp -a /usr/local/bin/kubectl /usr/local/bin/kubectl.bak-k3s
  log "已备份原 kubectl → /usr/local/bin/kubectl.bak-k3s"
fi

# ---------- 2. 内核模块（幂等） ----------
# xt_multiport：k3s 1.36 网络策略（kube-router）建规则依赖，缺了会 panic crash-loop
modprobe overlay br_netfilter nf_conntrack xt_multiport 2>/dev/null || true
printf 'overlay\nbr_netfilter\nnf_conntrack\nxt_multiport\n' > /etc/modules-load.d/k3s.conf

# ---------- 3. 选 docker.io 镜像源 + registries.yaml（containerd 不继承 docker daemon 配置） ----------
MIRROR=""
for m in "${MIRROR_CANDIDATES[@]}"; do
  code=$(curl -sm8 -o /dev/null -w '%{http_code}' "$m/v2/" || true)
  if [ "$code" = "200" ] || [ "$code" = "401" ]; then MIRROR="$m"; break; fi
done
[ -n "$MIRROR" ] || die "候选 docker.io 镜像源全部不可达"
log "选用 docker.io 镜像源: $MIRROR"
mkdir -p /etc/rancher/k3s
cat > /etc/rancher/k3s/registries.yaml <<EOF
mirrors:
  docker.io:
    endpoint:
      - "$MIRROR"
EOF

# ---------- 4. 安装 k3s（rancher CN mirror，精简组件） ----------
log "下载 k3s 安装脚本（rancher-mirror.rancher.cn）..."
curl -sfL https://rancher-mirror.rancher.cn/k3s/k3s-install.sh -o /tmp/k3s-install-main.sh
log "安装 k3s server（--node-ip $NODE_IP，disable traefik/servicelb/metrics-server）..."
INSTALL_K3S_MIRROR=cn sh /tmp/k3s-install-main.sh server \
  --node-ip "$NODE_IP" \
  --disable traefik --disable servicelb --disable metrics-server \
  --write-kubeconfig-mode 600
rm -f /tmp/k3s-install-main.sh

# ---------- 5. 等节点 Ready ----------
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
ready=""
for i in $(seq 1 60); do
  ready=$(kubectl get nodes -o jsonpath='{.items[0].status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)
  [ "$ready" = "True" ] && break
  sleep 3
done
if [ "$ready" != "True" ]; then
  kubectl get nodes -o wide 2>/dev/null || true
  journalctl -u k3s --no-pager -n 40 2>/dev/null || true
  die "节点 3 分钟未 Ready"
fi
kubectl get nodes -o wide

# ---------- 6. zhangliu kubeconfig（免 sudo kubectl） ----------
HOME_Z=$(getent passwd zhangliu | cut -d: -f6)
install -d -o zhangliu -g zhangliu -m 755 "$HOME_Z/.kube"
install -o zhangliu -g zhangliu -m 600 /etc/rancher/k3s/k3s.yaml "$HOME_Z/.kube/config"
log "kubeconfig → $HOME_Z/.kube/config"

# ---------- 7. 预拉取验证用镜像 ----------
# 注：ctr 不走 hosts.toml mirror（CRI 层特性），直连被墙时由 docker 经 mirror 兜底 import
norm_ctr() { case "$1" in */*) echo "docker.io/$1";; *) echo "docker.io/library/$1";; esac; }
norm_mir() { case "$1" in */*) echo "$1";; *) echo "library/$1";; esac; }
MHOST="${MIRROR#https://}"
for img in "${IMAGES[@]}"; do
  full=$(norm_ctr "$img")
  if k3s ctr -n k8s.io images pull "$full" >/dev/null 2>&1; then
    log "containerd 拉取成功: $full"
    continue
  fi
  log "ctr 直连失败，docker 经镜像源兜底: $img"
  docker pull "$MHOST/$(norm_mir "$img")" >/dev/null || die "docker 经 $MIRROR 拉取失败: $img"
  docker tag "$MHOST/$(norm_mir "$img")" "$img"
  docker save "$img" | k3s ctr -n k8s.io images import - >/dev/null || die "ctr import 失败: $img"
  k3s ctr -n k8s.io images tag "$img" "$full" >/dev/null || die "ctr tag 失败: $full"
  log "docker save → ctr import + tag 成功: $full"
done

# ---------- 8. swarm 共存回归 ----------
log "swarm 回归检查..."
if docker service ls --format '{{.Replicas}}' | grep -q '^0/'; then
  docker service ls | grep ' 0/' || true
  die "发现 0/N 的 swarm 服务"
fi
for ep in 4001 20131; do
  code=$(curl -sm5 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$ep/" || echo 000)
  log "  P0 127.0.0.1:$ep → HTTP $code"
done

log "安装完成: 节点 $(kubectl get nodes -o jsonpath='{.items[0].metadata.name}') | $(k3s --version | head -1) | 镜像源 $MIRROR"
