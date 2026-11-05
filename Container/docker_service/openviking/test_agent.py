#!/usr/bin/env python3
"""OpenViking Agent 接入测试脚本"""
import json, requests, uuid

BASE = "https://openviking.r9zbjcb.dpdns.org"
API_KEY = "<REDACTED>"
HEADERS = {"X-API-Key": API_KEY, "Content-Type": "application/json"}

def req(method, path, **kw):
    url = f"{BASE}{path}"
    r = requests.request(method, url, headers=HEADERS, timeout=30, **kw)
    try:
        return r.json()
    except:
        return {"status": r.status_code, "text": r.text}

def main():
    print("=== 1. Health ===")
    print(json.dumps(req("GET", "/bot/v1/health"), indent=2, ensure_ascii=False))

    print("\n=== 2. Chat (non-stream) ===")
    chat = req("POST", "/bot/v1/chat", json={"message": "你好，你是谁？"})
    print(json.dumps(chat, indent=2, ensure_ascii=False))
    sid = chat.get("session_id")

    print("\n=== 3. Sessions ===")
    print(json.dumps(req("GET", "/bot/v1/sessions"), indent=2, ensure_ascii=False))

    if sid:
        print(f"\n=== 4. Session Detail ({sid}) ===")
        print(json.dumps(req("GET", f"/bot/v1/sessions/{sid}"), indent=2, ensure_ascii=False))

    print("\n=== 5. Chat with session_id ===")
    chat2 = req("POST", "/bot/v1/chat", json={"message": "刚才我问了什么？", "session_id": sid})
    print(json.dumps(chat2, indent=2, ensure_ascii=False))

if __name__ == "__main__":
    main()
