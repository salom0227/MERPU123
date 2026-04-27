# =====================================================
# STAGE 1: BUILD
# =====================================================
FROM node:20-alpine AS builder

WORKDIR /app

# Cache dependencies separately
COPY package*.json ./
RUN npm ci --frozen-lockfile

# Copy source
COPY . .

# Build production bundle
RUN npm run build

# =====================================================
# STAGE 2: PRODUCTION (Nginx)
# =====================================================
FROM nginx:1.25-alpine AS production

# Remove default nginx config
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom nginx config
COPY nginx/nginx.conf /etc/nginx/conf.d/app.conf

# Copy built files from builder
COPY --from=builder /app/dist /usr/share/nginx/html

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
  CMD wget -qO- http://localhost/health || exit 1

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
