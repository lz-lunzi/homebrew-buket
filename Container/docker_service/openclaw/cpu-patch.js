// 256 核裸机上 uv_get_cpus(读 /proc/cpuinfo 462KB) 每次需 2-5 秒，openclaw
// liveness 采样器高频调用 os.cpus() 阻塞主线程与 sqlite worker。
// 缓存首次结果：CPU times 不再刷新、cpuCoreRatio 恒 0，仅影响诊断指标。
const os = require("node:os");
const orig = os.cpus;
let cached = null;
os.cpus = function () {
  if (!cached) cached = orig.call(os);
  return cached;
};
