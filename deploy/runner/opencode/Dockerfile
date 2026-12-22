# Build a TaskCraft runner and package it with a pinned OpenCode CLI.
FROM rust:1.96-bookworm AS runner-build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY crates ./crates
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release -p taskcraft-runner && cp target/release/taskcraft-runner /taskcraft-runner

FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git util-linux passwd \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 opencode \
    && useradd --system --uid 10001 --gid 10001 --no-create-home --home-dir /run/opencode/home --shell /usr/sbin/nologin opencode \
    && npm install --global @opencode/cli@2.2.5

COPY --from=runner-build /taskcraft-runner /usr/local/bin/taskcraft-runner
COPY deploy/runner/opencode/entrypoint.sh /usr/local/bin/taskcraft-opencode-entrypoint
COPY deploy/runner/opencode/run-opencode.sh /usr/local/bin/taskcraft-run-opencode
COPY deploy/runner/opencode/opencode.json /etc/opencode/opencode.json

RUN chmod 0755 /usr/local/bin/taskcraft-opencode-entrypoint /usr/local/bin/taskcraft-run-opencode \
    && mkdir -p /var/lib/taskcraft-runner /run/opencode /run/opencode-auth /skills/skills \
    && ln -s /skills/agent /etc/opencode/agent \
    && chmod 0700 /var/lib/taskcraft-runner /run/opencode-auth

ENV TASKCRAFT_RUNNER_CONFIG=/var/lib/taskcraft-runner/config.json \
    OPENCODE_MODEL=opencode-go/deepseek-v4.1-flash \
    OPENCODE_RUNTIME_DIR=/run/opencode \
    HOME=/run/opencode/home \
    XDG_CONFIG_HOME=/run/opencode/config \
    XDG_DATA_HOME=/run/opencode/data \
    XDG_STATE_HOME=/run/opencode/state \
    XDG_CACHE_HOME=/run/opencode/cache

WORKDIR /work
ENTRYPOINT ["/usr/local/bin/taskcraft-opencode-entrypoint"]
CMD ["run", "--once", "--command", "/usr/local/bin/taskcraft-run-opencode"]
