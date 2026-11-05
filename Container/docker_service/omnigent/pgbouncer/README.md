# Omnigent PgBouncer

稳定入口：应用 `DATABASE_URL` 永远指向 `omnigent_pgbouncer:6432`。

## 节点上的配置（ubuntu 本地盘，不进 git）

- `/docker-data/omnigent/pgbouncer/pgbouncer.ini`
- `/docker-data/omnigent/pgbouncer/userlist.txt`（权限 644；含业务口令，勿提交）

## 构建镜像（在 ubuntu 目标节点）

```bash
cd /path/to/omnigent/pgbouncer
docker build -t omnigent-pgbouncer:local .
```

## 后备库（2026-10-25 已删除）

ubuntu-home 上的 `omnigent-postgres-standby`（主库服务已停后成了孤儿）已删除，原来那套「pg_promote + 改 ini」的手动切换流程不再适用。omnigent 重新启用时如果需要高可用，按 `nodes/swarm.md`「PG 高可用」接 Spilo + haproxy，不要再起手动后备库。主库数据仍在 ubuntu `/docker-data/omnigent/postgres`。

## 注意

- `pool_mode=session`（transaction 会与 psycopg3 预处理语句冲突）
- postgres / pgbouncer 钉 `tier=primary`；应用可漂
