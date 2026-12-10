# AGENTS.md

Universal rules and development invariants for adding and maintaining agent kits in `herdr-sbx-box`.

## 1. Kit Architecture
- **Base Kit**: `herdr-sbx-kit` is the sole `kind: sandbox` (entrypoint: `[herdr]`).
  - Standard base image: `docker.io/sbx/shell-docker-image` (sbx >= v0.51.0).
- **Agent Mixins**: All AI coding harnesses must be standalone `kind: mixin` kits.

## 2. sbx Engine & Credential Rules
- **Positional Kit Reference (sbx >= v0.42)**: `sbx run` and `sbx create` accept the base sandbox kit reference directly as the positional argument (`sbx run [flags] <sandbox-kit-ref> [path]`). The `--kit` flag is exclusively used for mixins.
- **OAuth Restriction**: `oauth:` is only valid on `kind: sandbox`. Never declare `oauth:` in a mixin (causes HTTP 400). Host OAuth must be declared centrally in `herdr-sbx-kit`.
- **No Duplicate Services**: A `service:` cannot be declared in both base and mixin kits. Put shared host secrets in `herdr-sbx-kit` with `required: false`.
- **Image & Port Operations (sbx >= v0.54)**:
  - Remove base/template images using `sbx template rm [-f] <IMAGE_ID|TAG>` (note that `sbx prune` only prunes stopped sandboxes).
  - Manage sandbox ports via `sbx port ls|publish|unpublish <SANDBOX>` (`sbx ports` is deprecated).

## 3. Startup Script Contracts
- **Command Schema**: `setup.startup[].command` must be a string array (`["bash", "-c", "..."]`), never a bare string.
- **PATH Export**: The startup dispatcher runs with a minimal system PATH. Always start scripts with:
  ```bash
  export PATH="/home/agent/.local/bin:/usr/local/share/npm-global/bin:$PATH"
  ```
- **Binary Discovery**: If an agent installs binaries outside `/home/agent/.local/bin` (e.g. `~/.opencode/bin`, `~/.grok/bin`), either symlink them into `/home/agent/.local/bin` during `setup.install` or persist their bin directory into `/etc/sandbox-persistent.sh` and `~/.bashrc` during `setup.startup`.

## 4. Standard Workflow for Adding a New Agent
When adding a new agent mixin kit:
1. **Native YOLO Mode**: Configure zero-confirmation / unrestricted mode natively through the agent's config files or flags. Pre-seed onboarding and workspace trust flags so it runs headlessly without prompts. Disable background update prompts (e.g. `"update": "disable"`) for deterministic operation.
2. **Safe Config Merging**: If the agent shares configuration files (e.g. `settings.json`, `opencode.json`), merge updates idempotently (e.g. via `jq`) to avoid wiping Herdr hooks.
3. **Directory Pre-creation & Herdr Auto-Integration**: Ensure the agent's target configuration or extension directory is created before invoking `herdr integration install <target>` (which checks for directory existence):
   ```bash
   if command -v <cli> >/dev/null 2>&1; then
     mkdir -p "$HOME/<target-config-or-extension-dir>"
     herdr integration install <target>
   fi
   ```
4. **Validation**: Ensure `sbx kit validate <kit-dir>` passes and verify multi-agent assembly via `sbx create`.
