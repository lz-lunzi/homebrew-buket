FROM node:24

RUN http_proxy= https_proxy= HTTP_PROXY= HTTPS_PROXY= npm install -g --registry=https://registry.npmmirror.com @prismshadow/penguin-cli@0.2.0

ENV PENGUIN_HOME=/app/data
ENV HOST=0.0.0.0
ENV PORT=7364

EXPOSE 7364

CMD ["penguin", "web"]