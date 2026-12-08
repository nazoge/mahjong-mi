FROM node:24-bookworm-slim

WORKDIR /app
ENV NODE_ENV=production DATA_DIR=/app/data PORT=3000

COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts \
    && install -d -o node -g node /app/data

COPY server/ ./server/
COPY public/ ./public/

USER node
EXPOSE 3000
CMD ["node", "server/index.js"]
