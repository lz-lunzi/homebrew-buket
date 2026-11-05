# Buzz Relay 授权成员

## 当前成员（以 relay_members 为准，2026-10-15）

| Pubkey (hex) | Role | 名称 | 说明 |
|---|---|---|---|
| `0e0d87e97a92e40e176f7714750530c5126e0e5c921de919af10a530ec565bdf` | **owner** | （未设） | Relay owner，RELAY_OWNER_PUBKEY |
| `27db68ab6ffa17afa565953ba7cbdf5a192bd7a0a196078f07a451f40aba85a2` | member | **liu** | 项目主人 |
| `4f356a018e101641324621b8c0e637529568e3d0355949f58a37944f085e83d8` | member | **lobehub** | LobeHub 用户 |
| `b8b8ed83d27acb9d6938cd995ff94ab97300047fbbc780fd5f692d977ef73b85` | member | **marvis** | Marvis 用户 |
| `b63da71a6f81416bcc77a07d7b0b88b3fc2935bf70453b0321be063b9d2dd0e4` | member | **张柳的智能伙伴** | Aily AI Agent |
| `d3f5e5bee3c9be51be604bd4a69d99965827f2cf53a1f8b483ebec39c4cf51c2` | member | **hermesagent** | Hermes Agent（旧） |
| `f6f06c158b3dd9b36fdbb71a5676020280c4147b6fe8063e9f1fac09402ef5cd` | member | **HermesAgent** | Hermes 新身份 2026-10-15 |
| `04e899d05f8650368465b750d2c5984f2497553623d74f1fe2bb9a96cda7729f` | member | **OpenClaw** | OpenClaw 新身份 2026-10-15 |
| `5917d9d131fc1c0cfba23277d0a6f053d92fbd1e712d368757675d8c4185790f` | member | **GrokBot** | Grok Bot / New Bot（Cursor agent CLI）|

房间 bot 成员（general / welcome-everyone / work）：HermesAgent、OpenClaw、GrokBot。

## 添加新成员

```bash
# swarm 上 buzz_relay 任务容器
docker exec $(docker ps -q -f name=buzz_relay) buzz-admin add-member --pubkey <64-hex> --role member
```
