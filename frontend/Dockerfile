# Build stage
FROM oven/bun:1.2.16-alpine AS builder

WORKDIR /build

# Copy package files and lock file
COPY package.json bun.lock ./
COPY turbo.json ./

# Copy workspace configurations
COPY web/package.json ./web/
COPY packages/ ./packages/

# Install dependencies
RUN bun install --frozen-lockfile

# Copy source code
COPY . .

# Build the application
RUN bun run build

# Production stage
FROM node:18-alpine

WORKDIR /app

# Copy entire built web directory with dist
COPY --from=builder /build/web/dist ./web/dist
COPY --from=builder /build/web/node_modules ./web/node_modules
COPY --from=builder /build/node_modules ./node_modules

# Expose port
EXPOSE 3000
ENV HOST=0.0.0.0
ENV PORT=3000

# Start the Astro SSR server
CMD ["node", "./web/dist/server/entry.mjs"]