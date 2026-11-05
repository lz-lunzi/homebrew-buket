FROM alpine:3.20
# docker.io/edoburu/pgbouncer 在 ubuntu 拉不动时用本机构建（apk 走阿里云）
RUN sed -i 's#dl-cdn.alpinelinux.org#mirrors.aliyun.com#g' /etc/apk/repositories \
 && apk add --no-cache pgbouncer libpq busybox-extras \
 && mkdir -p /etc/pgbouncer /var/log/pgbouncer /var/run/pgbouncer \
 && chown -R nobody:nobody /etc/pgbouncer /var/log/pgbouncer /var/run/pgbouncer
EXPOSE 6432
USER nobody
HEALTHCHECK --interval=10s --timeout=5s --retries=5 --start-period=20s \
  CMD nc -z 127.0.0.1 6432 || exit 1
CMD ["pgbouncer", "/etc/pgbouncer/pgbouncer.ini"]
