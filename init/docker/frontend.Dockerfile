# syntax=docker/dockerfile:1.6
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
COPY pnpm-lock.yaml ./pnpm-lock.yaml 2>/dev/null || true
COPY yarn.lock ./yarn.lock 2>/dev/null || true

RUN if [ -f pnpm-lock.yaml ]; then \
        corepack enable pnpm \
        && pnpm install --frozen-lockfile; \
    elif [ -f yarn.lock ]; then \
        corepack enable yarn \
        && yarn install --frozen-lockfile; \
    else \
        npm ci; \
    fi

COPY . .
RUN npm run build --if-present || \
    (echo "Expected npm run build script in frontend/package.json" && exit 1)

FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=4173

COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
COPY package*.json ./

EXPOSE 4173

CMD ["sh", "-c", "npm run preview -- --host ${HOST} --port ${PORT}"]
