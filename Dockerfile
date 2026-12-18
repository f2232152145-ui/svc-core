# Neutral-named service image (no proxy-related words in repo/image/service names).
# Tested core release: v26.11.9 (asset: Xray-linux-64.zip -> contains xray, geoip.dat, geosite.dat)
ARG CORE_VERSION=v26.11.9

FROM alpine:3.20 AS fetch
ARG CORE_VERSION
RUN apk add --no-cache curl unzip ca-certificates && \
    curl -fsSL -o /tmp/core.zip \
      "https://github.com/XTLS/Xray-core/releases/download/${CORE_VERSION}/Xray-linux-64.zip" && \
    mkdir -p /out && unzip -q -o /tmp/core.zip -d /out && \
    mv /out/xray /out/core && chmod +x /out/core && \
    rm -f /tmp/core.zip

FROM alpine:3.20
RUN apk add --no-cache gettext ca-certificates nginx && \
    rm -f /etc/nginx/http.d/default.conf
COPY --from=fetch /out/core /usr/local/bin/core
COPY --from=fetch /out/geoip.dat /usr/local/bin/geoip.dat
COPY --from=fetch /out/geosite.dat /usr/local/bin/geosite.dat
COPY config.template.json /usr/local/etc/node/config.template.json
COPY nginx.template.conf /etc/nginx/http.d/node.template.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Most PaaS platforms inject PORT; 8080 is only a local default.
ENV PORT=8080
EXPOSE 8080
CMD ["/entrypoint.sh"]
