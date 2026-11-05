qwenpaw/ — QwenPaw 个人 AI 助手（agentscope-ai/QwenPaw），swarm 钉 ubuntu。

- 部署: `nodes/stack.sh qwenpaw deploy ubuntu`
- 端口: 8323 → 8088（Console）
- 数据: `/docker-data/jfs-ol/qwenpaw/{working,backups}`（jfs-ol）；secrets `/docker-data/qwenpaw/secrets`（本地盘例外，凭证不上网盘）
- 鉴权: QWENPAW_AUTH_ENABLED=true，admin / 见 stack.override.yml
- 公网: `https://qwenpaw.r9zbjcb.dpdns.org`（edge tunnel → 8323，routing.yml ubuntu-1 段）
