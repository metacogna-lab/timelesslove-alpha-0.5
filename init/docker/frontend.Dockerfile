# syntax=docker/dockerfile:1.6
FROM oven/bun:1.1 AS base
WORKDIR /app

# Install curl for health checks
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Copy package files
COPY package.json bun.lock tsconfig.json* ./

# Install dependencies
RUN bun install --frozen-lockfile

# Copy source code (including index.html and index.ts)
COPY . .

# Expose port
EXPOSE 3000

# Run the Bun server
CMD ["bun", "run", "index.ts"]
