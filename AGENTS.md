# AGENTS.md

Universal rules and development invariants for adding and maintaining Sandbox Kit v3 agent kits in `herdr-sbx-box`.

## 1. Kit Architecture (Sandbox Kit v3)
- **Format**: Every kit uses Sandbox Kit **v3** (`# syntax=docker/sandbox-kit:3`, `schemaVersion: "3"`), paired as `<kit-dir>/<kit-dir>.yaml` and `<kit-dir>/<kit-dir>.dockerfile`. Do not mix v3 kits with legacy v1/v2 `spec.yaml` kits.
- **Base Workload**: `herdr-sbx-kit` is the sole `kind: workload` (declares `com.docker.sandbox/sbx@1`, `FROM docker.io/sbx/shell-docker-image`, `ENTRYPOINT ["herdr"]`, pre-installs `herdr` and `herdr-core` / `hc` at build time).
- **Agent Mixins**: All AI coding harnesses are standalone `kind: mixin` kits built as multi-stage `FROM scratch` overlays.
  - Install CLIs during image build (not `lifecycle.install`) and verify `<cli> --version` in the Dockerfile after relocating/staging into `/out`.
  - Prefer `/opt/<agent>` and `/usr/local/bin/<cmd>` in overlays. If an installer requires `/home/agent/...`, mirror directory ownership with `chown --reference` on `/out/home` and `/out/home/agent` so the overlay never hands `/home` or `/home/agent` away to `root`.
  - A mixin's Dockerfile `ENV` is not merged into the composed workload's OCI config; export mixin environment variables via `/etc/profile.d/<agent>-env.sh` (automatically sourced by `herdr-sbx-kit`'s `.bashrc` and `/etc/sandbox-persistent.sh`).

## 2. sbx Engine & Credential Rules
- **Positional Kit Reference**: `sbx run` and `sbx create` accept the base workload kit reference directly as the positional argument (`sbx run [flags] <workload-kit-ref> [path]`). The `--kit` flag is exclusively used for mixins.
- **Single Credential Owner**: Each `(service, phase)` pair in `com.docker.sandbox/credential@1` can only be declared by one kit in a composition. Keep shared provider credentials (`openai`, `antigravity`, `anthropic`, `xai`) in `herdr-sbx-kit`; put agent-specific providers (`openrouter`, `deepseek`, `xiaomi`) in their owning mixin.
- **Explicit Optionality**: v3 `credential@1` entries are required by default. Always set `optional: true` on non-mandatory credentials.
- **Exact Inject Domains**: Every `apiKey.inject[].domain` must appear as an exact host entry in the same phase's `com.docker.sandbox/network-policy@1` allow list (wildcards such as `**` do not satisfy inject validation).
- **OAuth Credential Files**: Use declarative `oauth.credentialFile.structure` maps (not raw v2 `template` strings) and omit legacy `skipIfEnv`.
- **Image, Builder & Port Operations**:
  - Manage source-kit build cache via `sbx kit builder status|history|rm`.
  - Remove base/template images via `sbx template rm [-f] <IMAGE_ID|TAG>`.
  - Manage sandbox ports via `sbx port ls|publish|unpublish <SANDBOX>`.

## 3. Lifecycle Startup Hook Contracts
- **Deny-by-Default Env**: v3 `com.docker.sandbox/lifecycle@1` hooks only inherit baseline `PATH` and `HOME`. Explicitly declare every additional environment variable a hook (or its child processes) reads under `env: [...]` (e.g., `WORKSPACE_DIR`, `SBX_CRED_*_MODE`, `MCP_GATEWAY_URL`, `MCP_SENTINEL_TOKEN_NAME`).
- **POSIX-Safe Scripts**: Write `lifecycle@1.startup[].command` as idempotent shell scripts (avoid bash-only syntax like `<(...)` process substitution when not explicitly invoking `bash`).
- **PATH Export**: When invoking installed CLIs inside startup hooks, ensure `/home/agent/.local/bin:/usr/local/bin:/usr/local/share/npm-global/bin` is on `PATH`.

## 4. Standard Workflow for Adding a New Agent
When adding a new agent mixin kit:
1. **Build-Time Overlay**: Create `<agent>-mixin-kit/<agent>-mixin-kit.yaml` and `<agent>-mixin-kit/<agent>-mixin-kit.dockerfile`. Install the CLI in a `build` stage, stage payload into `/out`, verify `--version`, and export any required env vars via `/out/etc/profile.d/<agent>-env.sh`.
2. **Native YOLO Mode**: Configure zero-confirmation / unrestricted mode natively via `lifecycle@1.startup` or `lifecycle@1.files` (`overwrite: false`). Disable background update prompts for deterministic operation.
3. **Safe Config Merging**: Merge shared configuration files (e.g. `settings.json`, `opencode.json`) idempotently via `jq` so Herdr hooks are preserved.
4. **Directory Pre-creation & Herdr Auto-Integration**: Pre-create the agent's target config/extension directory in `herdr-sbx-kit`'s startup hook before invoking `herdr integration install <target>`:
   ```bash
   if command -v <cli> >/dev/null 2>&1; then
     mkdir -p "$HOME/<target-config-or-extension-dir>"
     herdr integration install <target>
   fi
   ```
5. **Validation**: `sbx kit validate` does not support v3 source kits; validate and test by building and assembling with `sbx create` (which invokes the `# syntax=docker/sandbox-kit:3` BuildKit frontend), then verify CLI versions, mixin env vars, and `herdr integration status` inside the sandbox.
