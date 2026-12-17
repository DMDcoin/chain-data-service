# syntax=docker/dockerfile:1

FROM node:24-alpine@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS build

WORKDIR /app

# toolchain for bcrypt in case no prebuilt binary matches the platform
RUN apk add --no-cache python3 make g++

COPY package.json package-lock.json ./

# bcrypt is the only dependency whose install script is required
RUN npm ci --ignore-scripts --no-audit --no-fund \
    && npm rebuild bcrypt

COPY tsconfig.json ./
COPY src ./src

RUN npm run build \
    && npm prune --omit=dev --ignore-scripts --no-audit --no-fund

FROM node:24-alpine@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f

LABEL org.opencontainers.image.title="chain-data-service" \
      org.opencontainers.image.licenses="AGPL-3.0-only"

ENV NODE_ENV=production

# drop package managers not needed at runtime
RUN apk upgrade --no-cache \
    && apk del --no-cache apk-tools ssl_client \
    && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
        /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
        /opt/yarn-v* /usr/local/bin/yarn /usr/local/bin/yarnpkg

WORKDIR /app

COPY --from=build /app/package.json ./
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist

USER node

EXPOSE 4000

CMD ["node", "dist/app.js"]
