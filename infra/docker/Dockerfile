FROM node:22.16.0-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates openssl postgresql-client python3 python3-yaml && rm -rf /var/lib/apt/lists/* \
    && npm install --global pnpm@10.18.3
WORKDIR /workspace
COPY . .
RUN if [ -f pnpm-lock.yaml ]; then pnpm install --frozen-lockfile; else pnpm install --no-frozen-lockfile; fi
RUN pnpm build
# Local-only image: includes dev tooling for migrations and CI. Not a production image.
