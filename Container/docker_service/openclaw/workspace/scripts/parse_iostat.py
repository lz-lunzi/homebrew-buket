#!/usr/bin/env python3
"""
iostat 日志解析脚本 - 提取磁盘IO瓶颈关键指标
Usage: python3 parse_iostat.py <iostat_output.txt>
"""
import sys, re

def parse_iostat(text):
    """解析 iostat -x 1 输出，提取关键指标"""
    lines = text.strip().split('\n')
    devices = {}
    current_device = None
    
    for line in lines:
        # Skip headers and blank lines
        if not line.strip() or 'Device' in line or 'Linux' in line:
            continue
        parts = line.split()
        if len(parts) < 14:
            continue
        dev = parts[0]
        if dev not in devices:
            devices[dev] = {
                'samples': 0, 'util': [], 'await': [], 'svctm': [],
                'r_s': [], 'w_s': [], 'rkB_s': [], 'wkB_s': [],
                'areq_sz': [], 'aqu_sz': []
            }
        d = devices[dev]
        d['samples'] += 1
        try:
            d['r_s'].append(float(parts[3]))     # r/s
            d['w_s'].append(float(parts[4]))     # w/s
            d['rkB_s'].append(float(parts[5]))   # rkB/s
            d['wkB_s'].append(float(parts[6]))   # wkB/s
            d['aqu_sz'].append(float(parts[7]))   # aqu-sz
            d['areq_sz'].append(float(parts[8]))  # areq-sz
            d['await'].append(float(parts[9]))    # await
            d['svctm'].append(float(parts[10]))   # svctm
            d['util'].append(float(parts[13]))    # %util
        except (IndexError, ValueError):
            continue
    
    return devices

def analyze(devices):
    """分析并输出瓶颈报告"""
    print("=" * 70)
    print("磁盘 IO 瓶颈分析报告")
    print("=" * 70)
    
    for dev, d in sorted(devices.items()):
        if d['samples'] == 0:
            continue
        avg = lambda lst: sum(lst) / len(lst) if lst else 0
        p95 = lambda lst: sorted(lst)[int(len(lst) * 0.95)] if len(lst) > 20 else max(lst) if lst else 0
        
        avg_util = avg(d['util'])
        avg_await = avg(d['await'])
        avg_svctm = avg(d['svctm'])
        avg_r = avg(d['r_s'])
        avg_w = avg(d['w_s'])
        avg_rkb = avg(d['rkB_s'])
        avg_wkb = avg(d['wkB_s'])
        avg_areq = avg(d['areq_sz'])
        avg_aqu = avg(d['aqu_sz'])
        p95_await = p95(d['await'])
        p95_util = p95(d['util'])
        
        print(f"\n📊 设备: {dev} (采样 {d['samples']} 次)")
        print(f"  %util    avg={avg_util:.1f}%  p95={p95_util:.1f}%")
        print(f"  await    avg={avg_await:.2f}ms  p95={p95_await:.2f}ms")
        print(f"  svctm    avg={avg_svctm:.2f}ms")
        print(f"  IOPS     r={avg_r:.0f}/s  w={avg_w:.0f}/s  total={avg_r+avg_w:.0f}/s")
        print(f"  吞吐     r={avg_rkb:.0f}kB/s  w={avg_wkb:.0f}kB/s  total={avg_rkb+avg_wkb:.0f}kB/s")
        print(f"  areq-sz  avg={avg_areq:.0f}KB")
        print(f"  aqu-sz   avg={avg_aqu:.2f}")
        
        # 瓶颈判断
        bottlenecks = []
        if avg_util > 80:
            bottlenecks.append(f"⚠️  %util={avg_util:.0f}% > 80% -- 磁盘带宽打满")
        if avg_await > 20:
            bottlenecks.append(f"⚠️  await={avg_await:.1f}ms > 20ms -- IO 延迟过高")
        if avg_aqu > 2:
            bottlenecks.append(f"⚠️  aqu-sz={avg_aqu:.1f} > 2 -- IO 队列堆积")
        if avg_w > avg_r * 5 and avg_wkb > avg_rkb * 5:
            bottlenecks.append("⚠️  写密集型负载 (w:r >> 5:1)")
        if avg_areq > 256:
            bottlenecks.append(f"ℹ️  大块 IO (areq-sz={avg_areq:.0f}KB) -- 顺序 IO 为主")
        elif avg_areq < 8:
            bottlenecks.append(f"ℹ️  小块 IO (areq-sz={avg_areq:.0f}KB) -- 随机 IO 为主")
        
        if bottlenecks:
            print(f"  诊断:")
            for b in bottlenecks:
                print(f"    {b}")
        else:
            print(f"  诊断: ✅ 未发现明显瓶颈")
    
    print("\n" + "=" * 70)
    print("建议:")
    print("  1. %util 持续 >90% -> 磁盘规格升级或分散 IO")
    print("  2. await 远大于 svctm -> 队列等待长，考虑增加队列深度或并发")
    print("  3. 随机 IO 为主 -> 换 SSD 或增加 IOPS 配额")
    print("  4. 写密集 -> 检查是否有 fsync 频繁刷盘，考虑批量写/buffer")
    print("=" * 70)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(f"Usage: {sys.argv[0]} <iostat_output.txt>")
        print(f"  先运行: iostat -x 1 60 > iostat.log")
        sys.exit(1)
    with open(sys.argv[1]) as f:
        text = f.read()
    devices = parse_iostat(text)
    analyze(devices)
