# 磁盘清理 Skill

## 概述
Mac 磁盘清理指南，针对 228GB SSD 优化。当前使用 140GB (70%)，可用 61GB。

## 快速清理（安全，可立即执行）

### 1. Downloads 旧安装包 (1.9GB)
```bash
# 查看大文件
ls -lhS ~/Downloads | head -20

# 删除已安装的 DMG
rm -f ~/Downloads/*.dmg
rm -f ~/Downloads/*.pkg
```

**当前可清理：**
- `marvis_1.0.10047_arm64.dmg` (1.2GB)
- `TraeWork_CN-darwin-arm64.dmg` (327MB)
- `TraeWork_CN-darwin-arm64 (1).dmg` (327MB, 重复)
- `v2rayN-macos-arm64.dmg` (95MB)

### 2. Library/Caches (5.5GB)
```bash
# 查看缓存大小
du -sh ~/Library/Caches/* | sort -rh | head -15

# 清理所有缓存（安全，应用会自动重建）
rm -rf ~/Library/Caches/*

# 或选择性清理
rm -rf ~/Library/Caches/cn.trae.solo.app.ShipIt  # 1.2GB
rm -rf ~/Library/Caches/Homebrew                 # 1.0GB
rm -rf ~/Library/Caches/TRAE\ SOLO\ CN           # 997MB
rm -rf ~/Library/Caches/io.sentry                # 518MB
rm -rf ~/Library/Caches/trae-cli                 # 511MB
rm -rf ~/Library/Caches/node-gyp                 # 303MB
rm -rf ~/Library/Caches/@getpaseodesktop-updater # 293MB
rm -rf ~/Library/Caches/pip                      # 88MB
```

### 3. Library/Logs (344MB)
```bash
# 查看日志大小
du -sh ~/Library/Logs/* | sort -rh | head -10

# 清理旧日志
rm -rf ~/Library/Logs/com.tencent.mac.marvis  # 335MB
rm -rf ~/Library/Logs/WorkBuddy               # 9MB
```

### 4. Homebrew 清理
```bash
# 清理旧版本和缓存
brew cleanup --prune=all
brew autoremove
```

## 选择性清理（需确认）

### 5. macOS 壁纸/屏保 (2.9GB)
```bash
# macOS Sonoma 航拍屏保视频
du -sh ~/Library/Application\ Support/com.apple.wallpaper/aerials

# 如果不用航拍屏保，可删除
rm -rf ~/Library/Application\ Support/com.apple.wallpaper/aerials
```

### 6. 应用数据（按需）
```bash
# Marvis (腾讯应用) - 2.5GB
du -sh ~/Library/Application\ Support/com.tencent.mac.marvis

# TRAE SOLO CN (IDE) - 3.3GB
du -sh ~/Library/Application\ Support/TRAE\ SOLO\ CN

# Microsoft Edge - 1.1GB
du -sh ~/Library/Application\ Support/Microsoft\ Edge

# Edge Updater 旧版本 - 1.4GB
rm -rf ~/Library/Application\ Support/Microsoft/EdgeUpdater
```

### 7. Docker 清理
```bash
# 查看 Docker 磁盘使用
docker system df

# 清理未使用的镜像、容器、网络
docker system prune -af --volumes

# 清理构建缓存
docker builder prune -af
```

## 项目数据清理

### 8. Paperclip 备份（已清理）
```bash
# 自动备份（每小时 SQL dump）
du -sh ~/Code/docker-service/paperclip/instance/data/backups

# 运行日志
du -sh ~/Code/docker-service/paperclip/instance/data/run-logs

# 清理（服务会自动重建）
rm -rf ~/Code/docker-service/paperclip/instance/data/backups
rm -rf ~/Code/docker-service/paperclip/instance/data/run-logs
```

### 9. Nacos 日志
```bash
# 轮转日志
du -sh ~/Code/docker-service/nacos/logs

# 清理旧日志（保留当前）
cd ~/Code/docker-service/nacos/logs
find . -name '*.2026-08-2[0-3].0' -delete
find . -name '*.2026-08-1*.0' -delete
```

### 10. Omniroute 崩溃残留
```bash
# 崩溃恢复残留文件
du -sh ~/Code/docker-service/omniroute/data

# 清理（保留活跃文件）
cd ~/Code/docker-service/omniroute/data
rm -f storage.dump.sql recovered.sql recovered_full.sql
rm -f storage.sqlite.recovered storage.sqlite.recover-failed.*
rm -f storage.sqlite.corrupt.* storage.sqlite.corrupted*
rm -f storage.sqlite.before_recover.* storage.sqlite.bak.*
rm -f storage.sqlite.saved storage.sqlite.manualfix*
rm -f storage.sqlite.old_recover storage.sqlite.empty.*
```

## 定期维护脚本

### 自动清理脚本
```bash
#!/bin/bash
# ~/scripts/disk-cleanup.sh

set -euo pipefail

echo "=== 磁盘清理开始 ==="
df -h /System/Volumes/Data | tail -1

# 1. Downloads
echo "清理 Downloads..."
rm -f ~/Downloads/*.dmg ~/Downloads/*.pkg

# 2. Caches
echo "清理 Caches..."
rm -rf ~/Library/Caches/*

# 3. Logs
echo "清理 Logs..."
rm -rf ~/Library/Logs/com.tencent.mac.marvis
rm -rf ~/Library/Logs/WorkBuddy

# 4. Homebrew
echo "清理 Homebrew..."
brew cleanup --prune=all 2>/dev/null || true

# 5. Docker
echo "清理 Docker..."
docker system prune -af --volumes 2>/dev/null || true
docker builder prune -af 2>/dev/null || true

# 6. Paperclip backups
echo "清理 Paperclip backups..."
rm -rf ~/Code/docker-service/paperclip/instance/data/backups
rm -rf ~/Code/docker-service/paperclip/instance/data/run-logs

# 7. Nacos logs
echo "清理 Nacos logs..."
cd ~/Code/docker-service/nacos/logs
find . -name '*.2026-08-2[0-3].0' -delete 2>/dev/null || true
find . -name '*.2026-08-1*.0' -delete 2>/dev/null || true

echo "=== 磁盘清理完成 ==="
df -h /System/Volumes/Data | tail -1
```

### Cron 定时任务
```bash
# 每月 1 号凌晨 3 点执行
0 3 1 * * ~/scripts/disk-cleanup.sh >> ~/scripts/disk-cleanup.log 2>&1
```

## 监控脚本

### 磁盘使用率监控
```bash
#!/bin/bash
# ~/scripts/disk-monitor.sh

THRESHOLD=85
USAGE=$(df -h /System/Volumes/Data | awk 'NR==2 {gsub("%","",$5); print $5}')
AVAIL=$(df -h /System/Volumes/Data | awk 'NR==2 {print $4}')

if [ "$USAGE" -ge "$THRESHOLD" ]; then
  echo "⚠️  磁盘使用率 ${USAGE}%，可用 ${AVAIL}"
  # 发送通知（Gotify/邮件等）
fi
```

## 清理效果参考

| 清理项 | 大小 | 风险 |
|--------|------|------|
| Downloads DMG | 1.9GB | 无 |
| Library/Caches | 5.5GB | 无 |
| Library/Logs | 344MB | 无 |
| macOS 壁纸 | 2.9GB | 低 |
| Docker prune | 8-15GB | 低 |
| Paperclip backups | 16GB | 无 |
| Nacos logs | 600MB | 无 |
| Omniroute 残留 | 1.5GB | 无 |

**总计可释放：~35-45GB**

## 注意事项

1. **清理前备份重要数据**
2. **关闭相关应用再清理**（避免文件锁定）
3. **Docker 清理会删除未使用的镜像**（下次启动会重新拉取）
4. **Paperclip 备份删除后服务会自动重建**
5. **定期执行，避免磁盘满导致 OrbStack 崩溃**

## 验证命令

```bash
# 查看磁盘使用
df -h /System/Volumes/Data

# 查看各目录大小
du -sh ~/* | sort -rh | head -20
du -sh ~/Library/Caches/* | sort -rh | head -15
du -sh ~/Code/docker-service/* | sort -rh | head -20

# Docker 磁盘使用
docker system df
```
