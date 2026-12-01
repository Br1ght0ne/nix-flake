# nix-flake — agent guide

Personal and work macOS configuration using Den, nix-darwin and Home Manager.

## Layout

- `flake.nix` / `flake.lock`: inputs and flake-parts entry point.
- `modules/hosts.nix`: host declarations and feature selection.
- `modules/aspects/`: named Den aspects, containing `darwin`, `homeManager`, or both.
- `modules/aspects/brightone.nix`: minimal shared user/home identity.
- `modules/_system/_darwin/`: ordinary Darwin modules loaded by the system aspect
  through Den's `import-tree` battery.
- `modules/_assets/agents/`: shared Codex/Claude/Pi instructions and Pi extensions.
- `modules/flake-outputs.nix`: formatter, packages, checks and compatibility exports.
- `import-tree` loads modules under `modules/`. Underscore-prefixed paths such as
  `_assets/` and `_system/` are loaded separately.
- Hosts and homes are declared through Den; there are no `systems/` or `homes/`
  discovery directories. Aspects select packages explicitly.
- `tests/configuration.nix`: evaluated host selection assertions.
- `logs/`: freeform notes; not built.

Both hosts are aarch64-darwin with user `brightone` and include the `shared` aspect:

- `silicon`: personal Mac; shared, personal, gaming and tiling features, without work-dev.
- `iridium`: work Mac; shared essentials and work-dev, without personal-dev,
  personal-apps, gaming or Paneru.

`den.batteries.host-aspects` projects the selected host features into the user's
Home Manager configuration. Keep the shared and host-specific feature lists in
`modules/hosts.nix`.
`homeConfigurations.brightone` remains the personal profile; explicit standalone
profiles are `brightone@silicon` and `brightone@iridium`.

## Build and apply

From this checkout, build without activation:

```sh
nix build .#darwinConfigurations.iridium.system --no-link
nix build .#darwinConfigurations.silicon.system --no-link
```

For initial setup before `nh` is installed or the machine renamed, build the
intended host and then explicitly activate it when ready:

```sh
nix build .#darwinConfigurations.iridium.system
sudo ./result/sw/bin/darwin-rebuild switch --flake .#iridium
```

On future iridium, do not activate silicon. Activation is a separate step from
validation. If Nix is absent from PATH, its initial executable is
`/nix/var/nix/profiles/default/bin/nix`.

After setup, `nh darwin build` builds and `nh darwin switch` activates the current
host. `programs.nh.flake` points to the live checkout at
`~/dev/github.com/Br1ght0ne/nix-flake`; adjust that option if moving the repository.

## Features and packages

Add packages/settings to the appropriate aspect, then include the aspect on the
hosts that need it. Home Manager packages belong under `homeManager`; Homebrew
belongs under `darwin`. A feature may use both classes in the same file.
Default to nixpkgs when adding software. Use Homebrew only when explicitly
requested or when a suitable nixpkgs package is unavailable.
For GUI migrations, use upstream binary distributions or verify that the exact
Darwin output is available on `https://cache.nixos.org` before adopting a
source-built package. Recheck this when updating nixpkgs; do not assume cache
availability carries across pins. The cache preflight covers AltTab, Emacs,
ImHex, Itsycal, Moonlight, Sniffnet and Zed. Add new source-built GUI apps to
`scripts/gui-cache-paths.nix`. Nix may build small wrappers and configuration
files locally; it must not require compiling those GUI apps.

- `essential-apps`: Chrome, Raycast, Tinycast, Proton Pass, Itsycal, Thaw, rclone and Syncthing.
  Home Manager disables Raycast's self-updater and starts the Nix-managed version at
  login. The aspect overrides Raycast and Tinycast until nixpkgs reaches their required versions.
  Home Manager seeds Tinycast's writable `~/.config/tinycast/settings.json` from the
  repository defaults. Settings saved in the app take precedence on subsequent
  activations. Enable Settings File sync under Tinycast's Backup settings on each Mac.
  Avoid activating a generation with Raycast older than the version that last opened
  its database.
  The native macOS Telegram client remains on Homebrew (nixpkgs has Telegram Desktop).
  ProtonVPN also uses Homebrew: macOS requires its real app in `/Applications`
  to activate network extensions; the Home Manager location fails at runtime.
- `shell`: Nushell (the login shell on both Macs), Zsh, Ghostty with Monaspace, and shared CLI and Nix tools,
  including ripgrep, fd, GNU grep, mise and just.
- `editors`: Emacs, Helix, Neovim and Zed through Home Manager. Doom user files
  (`config.el`, `init.el`, `packages.el`) come from `modules/_assets/doom`; its
  checkout and package state remain unmanaged and writable. Zed uses the older
  declarative settings plus Codex ACP. Settings are immutable and must be edited
  in Nix; MCP servers are not configured. Do not put API keys in Nix settings.
- `work-dev`: nixpkgs Rust/Cargo, Node, Bun, Linear, OrbStack, ChatGPT, Slack
  and Gather V2.
- `ai-agents`: Home Manager Codex, Claude and Pi modules own instructions and
  settings. Claude/Pi retain their sandboxed packages and unboxed commands.
  Plain `codex` retains Codex's normal sandbox defaults. Home Manager merges
  model, reasoning, terminal-title, hook and memory preferences into writable
  local config, preserving IDE integration paths, plugin state and project trust.
  Opt-in `codex-boxed` uses
  `--no-daemon --dangerously-bypass-approvals-and-sandbox` inside the outer sandbox;
  its hook and terminal compatibility is unfinished. Orca and LM Studio
  are installed through Nix. LM Studio preferences are merged into its writable
  settings at activation; tokens and runtime state remain local. Quit LM Studio
  before switching to avoid concurrent writes. Shared instructions remain in
  `modules/_assets/agents/AGENTS.md`; Pi extensions remain ordinary source assets.
- `personal-dev`: the remaining broad personal package collection.
- `personal-apps`: Home Manager Discord, Obsidian and Thunderbird; supported native apps
  and fonts from nixpkgs. Remaining casks and Mac App Store apps are Darwin-only.
- `gaming`, `window-management`: silicon-only additions; Moonlight comes from Nix.

Homebrew auto-update and upgrade are disabled. Cleanup is `none`: manually
installed packages are not removed. Apps migrated to Nix may still have old
Homebrew copies; remove those only after activation and runtime verification.
Casks require checksums. No extra Homebrew taps are declared; Orca uses the local
Nix package, so the old `stablyai/orca` tap is unnecessary.

Remaining Brew exceptions are intentional: Calibre is marked broken on Darwin
at the current pin; Anki and Shattered Pixel Dungeon lack equivalent native app
bundles; Heroic and Parsec lack Darwin packages; the other retained casks have
no equivalent packaged native application at this pin. Do not replace Postgres.app,
Ollama.app or the native Telegram client with CLI-only or different clients merely
to reduce the cask count.

## Validation and formatting

If a tool for a one-off investigation is missing, use `nix shell` or `nix run`
to access it temporarily.

After editing Nix files, format them with the flake's pinned formatter via
`nix fmt`. Do not use an arbitrary `nixfmt` from PATH or a hard-coded Nix store
path, since its version may differ from the repository's formatter.

```sh
nix fmt
nix eval --impure --json --expr 'import ./tests/configuration.nix (builtins.getFlake (toString ./.))'
nix flake check --no-build
```

Add new files to Git before evaluating a Git-backed flake; alternatively use
`path:.` while developing. Assertions check both host selections; builds validate
full system and home closures. Do not claim a successful build from evaluation alone.

## Inputs

Aspects allow specific unfree packages with Den's `unfree` battery. Gather V2
is allowed by name in the package outputs that provide it to the work profile.
Local packages can be built without `NIXPKGS_ALLOW_UNFREE` or `--impure`.

## Updating dependencies

Keep existing pins unless an update is requested. For a full update, work from
the repository root on either Mac:

1. Run `nix flake update` to refresh all flake inputs. Review `git diff -- flake.lock`
   and check upstream release notes for changes that affect the configuration.
2. Run `bash scripts/gui-cache.sh check` (or `just check-gui-cache`) against the
   updated lockfile. The script checks the exact `aarch64-darwin` GUI outputs on
   `https://cache.nixos.org` without building packages. If an output is missing,
   resolve the pin or wait for the substitute before accepting the update.
3. Look under `modules/aspects/` for package `overrideAttrs` calls that replace
   `version` or `src`, often behind a `versionAtLeast` check. Look in
   `packages/*/package.nix` for pinned versions or release timestamps paired
   with a fixed source hash. Check those packages' upstream releases and compare
   them with the versions in the updated nixpkgs pin where applicable. Drop temporary
   overrides once nixpkgs provides a suitable version and packaging. For pins
   that still need updating, use the official release asset for the existing
   architecture, prefetch its hash with `nix store prefetch-file --json <url>`,
   and update the version, URL, hash and any version-dependent install paths
   together. Keep Raycast at or above the version that last opened its database.
4. Run the formatting and evaluation checks above, rerun the GUI cache check
   against the final configuration, build changed local packages with
   `nix build .#<package> --no-link`, and build both Darwin systems using the
   commands in **Build and apply**. Review the diff and commit the validated
   changes locally. Keep unrelated configuration changes separate.

For a nixpkgs-only update, use `bash scripts/gui-cache.sh update` (or
`just update-nixpkgs`). It stages the candidate lockfile and replaces `flake.lock`
only after every GUI cache lookup passes. For other individual inputs, use
`nix flake update <input>` and run the same validation against the result.

When nixpkgs lags behind a needed Raycast release, refresh the override in
`modules/aspects/essential-apps.nix`. Resolve the official arm64 download
redirect and prefetch the exact URL for its hash:

```sh
raycast_url=$(curl -fsSI -o /dev/null -w '%{redirect_url}' \
  'https://x.raycast-releases.com/download?platform=macos&architecture=arm64')
nix store prefetch-file --json "$raycast_url" | jq -r .hash
```

Update the version, URL, hash, and version comparison together. Build the
selected Raycast derivation and verify the bundle version and vendor signature.
For an upstream update, refresh `pkgs/by-name/ra/raycast/package.nix` in a
separate nixpkgs checkout and follow its contribution process. The Home Manager
updater preference belongs in this flake.

Den assembles all host and home configurations. Flake-parts assembles the
per-system outputs, and nixpkgs discovers local packages from
`packages/<name>/package.nix` for `packages.aarch64-darwin`. Den's `self'` and
`inputs'` batteries let aspects use `self'.packages.<name>` for local packages
and `inputs'.<input>.packages.<name>` for packages from other flakes.
`llm-agents` intentionally has its own nixpkgs pin. Other package
inputs follow the primary nixpkgs where configured. Paneru remains available for
silicon. Zed uses the default nixpkgs package through Home Manager.

Use `typos` for spelling checks; exceptions live in `.typos.toml`.

The agent publisher cache is declared in nixConfig. On an untrusted-user Nix
installation, accepting flake config alone does not grant daemon cache access;
use an administrator-approved cache configuration or signed store import.
First activation backs up unmanaged Home Manager targets with `.before-den`.
The existing force-managed Claude/Pi targets are exceptions and are replaced.

Nushell uses Home Manager's native session loader (`loadSessionVariables = true`).
Do not duplicate nix-daemon.sh in Nushell. Homebrew paths follow Nix paths;
LM Studio and local launcher directories are appended only when present.
Mise is available for project overrides, with an empty managed global tools table;
global tools such as yt-dlp are supplied by Nix.
