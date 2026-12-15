ARG NODE_VERSION=24.13.0-slim

# Stage 1: Dependencies
FROM node:${NODE_VERSION} AS dependencies
WORKDIR /app
COPY package.json package-lock.json* yarn.lock* pnpm-lock.yaml* ./
RUN --mount=type=cache,target=/root/.npm \
  if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; \
  elif [ -f yarn.lock ]; then corepack enable yarn && yarn install --frozen-lockfile; \
  elif [ -f pnpm-lock.yaml ]; then corepack enable pnpm && pnpm install --frozen-lockfile; \
  else echo "No lockfile found." && exit 1; fi

# Stage 2: Build
FROM node:${NODE_VERSION} AS builder
WORKDIR /app
COPY --from=dependencies /app/node_modules ./node_modules
COPY . .
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm run build

# Stage 3: Runner
FROM node:${NODE_VERSION} AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

COPY --from=builder --chown=node:node /app/public ./public
COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static
COPY --from=builder --chown=node:node /app/data ./data

# Install ONNX CPU-only, hapus binary CUDA/GPU, & beri izin tulis cache ke user node
RUN npm install --no-save --no-audit --no-fund onnxruntime-node onnxruntime-common @huggingface/transformers && \
    find /app/node_modules/onnxruntime-node -type f \( -name "*cuda*" -o -name "*tensorrt*" \) -delete || true && \
    rm -rf /root/.npm && \
    mkdir -p .next /app/node_modules/@huggingface/transformers/.cache && \
    chown -R node:node .next /app/node_modules/@huggingface/transformers

USER node
EXPOSE 3000

CMD ["node", "server.js"]