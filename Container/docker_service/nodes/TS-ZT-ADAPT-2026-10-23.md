# Tailscale / ZeroTier 适配 2026-10-23

## 新 Tailscale 账号
- Login: <REDACTED>
- MagicDNS: `*.tail176f80.ts.net`（SSH HostName 优先用短名 + `tailscale nc`）

## 节点（hostname 优先；IP 会变）
| 节点 | MagicDNS / HostName | 当前 TS IP | 状态 |
|--|--|--|--|
| 本机 FDQ | `fdq1c6gcd4` / `fdq1c6gcd4.tail176f80.ts.net` | 100.86.160.17 | online |
| Mac Mini | `liumac-mini` / `liumac-mini.tail176f80.ts.net` | 100.123.159.113 | online |
| ubuntu | `ubuntu` / `ubuntu.tail176f80.ts.net` | **100.82.246.114** | online |
| ubuntu-home | `ubuntu-home` / `ubuntu-home.tail176f80.ts.net` | 100.100.36.90 | **offline** |

## ZeroTier `08752e18b1ab66f3`
| 节点 | Node ID | ZT IP | 状态 |
|--|--|--|--|
| FDQ | 2dfff75604 | 10.52.180.10 | OK |
| Mac Mini | e95579e9a1 | 10.52.180.197 | OK |
| ubuntu | **66dab25f9d** | （待授权） | **ACCESS_DENIED** — Central 勾选 node `66dab25f9d` |
| ubuntu-home | — | — | 未上线 / 未 join |

## 旧 TS IP（作废）
- Mac 100.110.114.21 → liumac-mini
- ubuntu 100.113.73.61 → ubuntu（现 100.82.246.114）
- ubuntu-home 100.115.222.17 → ubuntu-home（现 100.100.36.90，离线）
- FDQ 100.102.196.83 → fdq1c6gcd4

## 待办
1. Central 授权 ubuntu node `66dab25f9d`
2. ubuntu-home 上电后 `sudo zerotier-cli join 08752e18b1ab66f3` 并授权
3. juicefs sentinel URL 里若仍写死旧 100.x，改为可达 hostname 或新 IP 后再切挂载
