# syntax=docker/dockerfile:1.6

FROM oven/bun:1.1 AS base
WORKDIR /app

COPY bun.lock package.json tsconfig.json* ./
RUN bun install --frozen-lockfile

COPY . .

# Default Bun script simply runs the entrypoint file.
CMD ["bun", "run", "index.ts"]
