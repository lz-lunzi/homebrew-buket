# ngrok TCP Tunnel for sing-box proxy

## Usage

1. Get authtoken from https://dashboard.ngrok.com/get-started/your-authtoken

2. Create `.env` file:
```bash
NGROK_AUTHTOKEN=your_token_here
```

3. Start:
```bash
cd ngrok && docker compose up -d
```

4. Check tunnel URL:
```bash
docker logs ngrok --tail 20
```

## Client config

```
Proxy:  https://admin:[REDACTED]@<ngrok-host>:<ngrok-port>
Skip cert verify: yes (self-signed)
```

## Notes

- Free plan: random port on restart, 1GB/month limit
- TCP tunnel exposes raw proxy, not HTTP
- Use `--proxy-insecure` with curl due to self-signed cert
