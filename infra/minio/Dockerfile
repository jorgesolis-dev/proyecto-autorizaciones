# Local/test only. Source pins from the upstream release pages, not third-party images.
FROM golang:1.24.8-bookworm AS build-server
WORKDIR /src
RUN git init -q && git fetch --depth=1 https://github.com/minio/minio.git 9e49d5e7a648f00e26f2246f4dc28e6b07f8c84a && git checkout --detach FETCH_HEAD && test "$(git rev-parse HEAD)" = 9e49d5e7a648f00e26f2246f4dc28e6b07f8c84a
RUN go mod download && go mod verify && CGO_ENABLED=0 go build -trimpath -buildvcs=true -o /minio .
FROM golang:1.24.8-bookworm AS build-client
WORKDIR /src
RUN git init -q && git fetch --depth=1 https://github.com/minio/mc.git 7394ce0dd2a80935aded936b09fa12cbb3cb8096 && git checkout --detach FETCH_HEAD && test "$(git rev-parse HEAD)" = 7394ce0dd2a80935aded936b09fa12cbb3cb8096
RUN go mod download && go mod verify && CGO_ENABLED=0 go build -trimpath -buildvcs=true -o /mc .
FROM debian:bookworm-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates diffutils && rm -rf /var/lib/apt/lists/*
FROM runtime AS server
COPY --from=build-server /minio /usr/local/bin/minio
LABEL org.opencontainers.image.source="https://github.com/minio/minio" org.opencontainers.image.revision="9e49d5e7a648f00e26f2246f4dc28e6b07f8c84a"
ENTRYPOINT ["/usr/local/bin/minio"]
FROM runtime AS client
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/*
COPY --from=build-client /mc /usr/local/bin/mc
LABEL org.opencontainers.image.source="https://github.com/minio/mc" org.opencontainers.image.revision="7394ce0dd2a80935aded936b09fa12cbb3cb8096"
ENTRYPOINT ["/usr/local/bin/mc"]
