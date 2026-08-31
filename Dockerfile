# syntax=docker/dockerfile:1

FROM golang:1.23-alpine AS api-builder
WORKDIR /src/api
COPY api/ ./
RUN CGO_ENABLED=0 GOOS=linux go test ./... \
    && CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/yinqiao-api ./cmd/yinqiao-api

FROM golang:1.23-alpine AS service-builder
WORKDIR /src/service
COPY service/ ./
RUN CGO_ENABLED=0 GOOS=linux go test ./... \
    && CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/yinqiao-service ./cmd/yinqiao-service

FROM alpine:3.21
RUN apk add --no-cache ca-certificates tzdata \
    && mkdir -p /data

COPY --from=api-builder /out/yinqiao-api /usr/local/bin/yinqiao-api
COPY --from=service-builder /out/yinqiao-service /usr/local/bin/yinqiao-service
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENV TZ=Asia/Shanghai \
    YINQIAO_API_LISTEN=127.0.0.1:18090 \
    YINQIAO_API_URL=http://127.0.0.1:18090/yinqiao/v1 \
    YINQIAO_SERVICE_LISTEN=0.0.0.0:14040 \
    YINQIAO_CREDENTIAL_FILE=/data/yinqiao-credentials.enc \
    YINQIAO_CREDENTIAL_KEY_FILE=/data/yinqiao-credentials.key \
    YINQIAO_SETTINGS_FILE=/data/yinqiao-settings.json

VOLUME ["/data"]

# Host networking is intentionally used by docker-compose.yml. The application
# dynamically changes its protocol listener port from the management UI, so a
# fixed EXPOSE/ports mapping would be misleading.
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
