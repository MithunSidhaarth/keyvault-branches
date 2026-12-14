# Builds two keyvault web branches, unmodified, at pinned commits, and runs the
# one selected at runtime by APP_BRANCH. Each service runs the real Axum server
# from its branch behind the proxy that lets it serve public traffic.
FROM rust:1-slim-bookworm AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ca-certificates \
 && rm -rf /var/lib/apt/lists/*

ARG REDESIGN_REPO=https://github.com/MithunSidhaarth/keyvault-redesign
ARG REDESIGN_COMMIT=3c21afda9c47876f8d23bd9d739530803c65a176
RUN git clone "$REDESIGN_REPO" /redesign \
 && cd /redesign \
 && git checkout --detach "$REDESIGN_COMMIT" \
 && test -z "$(git status --porcelain)" \
 && cargo build --release --locked

ARG WEBGL_UI_REPO=https://github.com/integral-830/keyvault
ARG WEBGL_UI_COMMIT=fa4ef80268b793ecb36d1a1fd705dabeed1f3346
RUN git clone "$WEBGL_UI_REPO" /webgl-ui \
 && cd /webgl-ui \
 && git checkout --detach "$WEBGL_UI_COMMIT" \
 && test -z "$(git status --porcelain)" \
 && cargo build --release --locked

FROM node:22-bookworm-slim
WORKDIR /app
COPY --from=build /redesign/target/release/keyvault ./keyvault-redesign
COPY --from=build /webgl-ui/target/release/keyvault ./keyvault-webgl-ui
COPY proxy.mjs ./proxy.mjs
ENV PORT=8080 \
    MAX_BODY_MB=25 \
    APP_BRANCH=redesign
EXPOSE 8080
CMD ["node", "proxy.mjs"]
