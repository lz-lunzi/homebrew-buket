#!/bin/bash
# 节点注册表（跨节点脚本共用：nodes/deploy-compose.sh、cloudflared/edge.sh）
# 新增节点：在此登记一行；公网入口（edge tunnel）接入见 cloudflared/edge.sh 头注释
# 2026-10-23：改用 Tailscale MagicDNS 主机名（稳定），勿再钉死 100.x
ssh_host_for() {
  case "$1" in
    ubuntu-1) echo "zhangliu@ubuntu" ;;
    ubuntu-home) echo "liu@ubuntu-home" ;;
    *)        echo "" ;;
  esac
}
