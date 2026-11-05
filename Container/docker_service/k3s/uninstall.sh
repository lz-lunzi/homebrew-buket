#!/usr/bin/env bash
# k3s 卸载（root 运行）：sudo bash uninstall.sh
# 只清 k3s 自身（systemd 单元 / iptables KUBE 链 / /var/lib/rancher）；不碰 docker/swarm/1Panel。
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "请 sudo 运行"; exit 1; }

if [ -x /usr/local/bin/k3s-uninstall.sh ]; then
  /usr/local/bin/k3s-uninstall.sh
else
  echo "k3s-uninstall.sh 不存在（未安装或已卸载）"
fi

# 提示还原被 k3s symlink 覆盖的 kubectl
if [ -f /usr/local/bin/kubectl.bak-k3s ]; then
  echo "如需还原原 kubectl，请手工执行: mv /usr/local/bin/kubectl.bak-k3s /usr/local/bin/kubectl"
fi

echo "--- swarm 共存回归检查 ---"
docker service ls --format '{{.Name}}: {{.Replicas}}'
for ep in 4001 20131; do
  echo "P0 127.0.0.1:$ep → HTTP $(curl -sm5 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$ep/" || echo 000)"
done
