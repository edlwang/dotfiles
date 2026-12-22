# dotfiles

Personal Linux dotfiles for desktops and headless machines, with Bash, Neovim,
SSH, coding-agent configuration, and a Sway desktop with Waybar and WezTerm.
`init.sh` symlinks tracked files into `$HOME`, so **editing a file here immediately
changes the live config** (the symlinks point back into this repo). There is no build step —
the "product" is the configuration itself — but `check.sh` provides repeatable
repository smoke checks. The Neovim config is the bulk of the repository.

## Contents

- [Quickstart](#quickstart)
- [Remote Linux and HPC](#remote-linux-and-hpc)
- [Repository layout](#repository-layout)
- [Common tasks](#common-tasks)
- [Dependencies](#dependencies)
- [Architecture](#architecture) — [Neovim](#neovim-nvim) · [WezTerm](#wezterm-wezterm) · [Sway](#sway-sway) · [Shell](#shell-bashrc-bash_aliases) · [Shared agent instructions](#shared-agent-instructions-shared) · [Claude Code](#claude-code-config-claude) · [Codex](#codex-config-codex) · [Antigravity](#antigravity-config-geminiantigravity-cli) · [jai sandbox](#sandboxing-ai-agents-with-jai-jai)
- [Optional per-machine git identity](#optional-per-machine-git-identity)

## Quickstart

```bash
git clone https://github.com/edlwang/dotfiles.git "$HOME/dotfiles/"
cd "$HOME/dotfiles"
./init.sh
./doctor.sh
```

Run setup as your regular user. Select the mode explicitly.

| Command | Provisioning |
| --- | --- |
| `./init.sh` | Shared configuration plus the Linux desktop, including Sway and its local template, swaylock, Waybar, Fuzzel, SwayNotificationCenter, Fcitx5, WezTerm, the nmtui palette used by Waybar, and the systemd user agent environment. Tries to enable and start `ssh-agent.socket`. |
| `./init.sh --headless` | Shared configuration for a remote server or HPC cluster. Existing desktop files and user services are left alone. |
| `./init.sh --help` | Show usage. |

Both modes link Bash and POSIX login configuration, Git, Neovim, the OpenSSH
client config, and the Codex, Claude, Antigravity and jai configurations.
They also attempt to create `~/py313` and generate Bash completions when the
relevant tools are available. Setup works from an SSH session in either mode.
A regular desktop login lets setup reach the systemd user manager. After the
next desktop login, follow the [fresh-login checks](#fresh-login-checks).

`dotfile_links.sh` lists the sources, destinations, backup subdirectories and
install groups used by both `init.sh` and `doctor.sh`. Add a list entry when a
config needs a new top-level symlink. Files inside an already-linked directory
are available through that directory link.

Setup backs up existing entries it replaces, including dangling symlinks, under
`~/dotfiles_backup_<timestamp>_<suffix>/`. It reuses existing correct links and
leaves machine-local overrides in place. Review backed-up files for settings you
still need. Within the backup directory, setup saves replaced Claude
`settings.json` and Codex `AGENTS.md` files under `claude/` and `codex/`
respectively. Replaced Antigravity `settings.json` and `AGENTS.md` files go
under `gemini/antigravity-cli/`.

Apply interactive Bash edits with `source ~/.bashrc` (alias `sbrc`).
Login environment edits take effect at the next login. Neovim changes take
effect on next launch. WezTerm auto-reloads its config on save.

## Remote Linux and HPC

Place the checkout at a stable path in your own home, then run:

```bash
cd "$HOME/dotfiles"
./init.sh --headless
./doctor.sh --headless
```

The installer needs Bash and standard Linux file utilities. Use the site's
available Git, OpenSSH and Neovim (0.11 or newer). Starship, uv, fzf, Cargo,
Pixi, Juliaup, completion tooling and the coding-agent executables are
optional for setup. The installer runs without root, a user systemd manager or
Fedora packages. Use site-supported software and environment modules where
available.

On a headless machine, setup warns and leaves the shell startup chain in place
if it finds an unmanaged `~/.profile`, `~/.bash_profile`, `~/.bashrc`,
`~/.bash_aliases`, `~/.shellenv`, or a `~/.bash_login` that a new
`~/.bash_profile` would supersede. Git, SSH, Neovim and coding-agent links
still install. Keep an existing login open while you review the reported files.
Integrate the desired shell settings into your current startup files, keeping
site module initialization and non-interactive hooks in the files that already
run them. If you decide to adopt the managed shell files, first save the originals
and retain the site initialization in the appropriate login or Bash startup
entry point. Use `~/.bashrc.local` for interactive settings. The headless doctor
reports this situation as a manual review item.

When uv is on PATH, setup runs `uv venv "$HOME/py313" --seed --python 3.13`
if the activation script is missing. This may download Python and seed
packages and use both home directory quota and uv cache space. On a
network-restricted login node, run `UV_OFFLINE=1 ./init.sh --headless`.
An offline attempt uses available local Python and cached data, and warns
if it cannot create the environment. Without uv, setup skips the venv.
Bash completions are generated by already-installed tools. Check local
policy and quota before allowing downloads. The first full Neovim launch can
fetch plugins and tools and compile extensions. Use `nvim --clean` when you
only need to verify the binary or must avoid bootstrapping. See the
[uv CLI reference](https://docs.astral.sh/uv/reference/cli/) and
[Neovim dependencies](#handled-inside-neovim).

### Skipjack manual verification

Confirm the site's current access, login-node and storage guidance through
your JHU support channels. Run these checks in a second session so you can
recover from a startup problem.

1. Compare the reported shell files and any generated backups with your
   existing setup. Confirm the startup files and private `*.local` files you
   want to keep are still in place.
2. Start a fresh login shell and check that Bash starts normally and any
   expected site initialization still runs.
3. Compare `printf '%s\n' "$PATH"` before and after setup. Check `type module`
   and `module list` if the site provides modules. Confirm that module-managed
   tools can still be located through PATH.
4. Run `git --version`, `git config --global --list --show-origin` and
   `nvim --version`. Run `nvim --clean` before allowing a full plugin bootstrap.
5. Check `command -v python3 uv` and their versions as applicable. If you chose
   to create the venv, source `~/py313/bin/activate` and check `python --version`.
6. Run `ssh -G YOUR_ALIAS` to inspect the effective SSH client options locally.
   Check `SSH_AUTH_SOCK` if you already use an agent. See
   [SSH client config](#ssh-client-config-ssh) for shared-home sockets.
7. From your workstation, use your normal access route and run
   `ssh YOUR_SKIPJACK_ALIAS 'printf "%s\n" non-interactive-ok'`. The command
   output should contain only that marker. Verify your usual SCP or rsync
   workflow if you use it.
8. In an existing authorized Slurm allocation or normal job workflow, check
   that `SLURM_JOB_ID`, PATH and any loaded modules are still available in the
   shell your job actually uses.

## Repository layout

```text
.
├── init.sh             Desktop and headless setup
├── doctor.sh           Read-only dependency, version, and symlink diagnostics
├── check.sh            Read-only repository configuration smoke checks
├── dotfile_links.sh    Managed symlinks for setup and doctor
├── shellenv            POSIX command lookup and PATH helpers
├── profile             Login environment → ~/.profile
├── bash_profile        Bash login entry point → ~/.bash_profile
├── bashrc              Interactive Bash configuration → ~/.bashrc
├── bash_aliases        Aliases and shell functions
├── environment.d/ssh-agent.conf  SSH agent socket for systemd user services
├── gitconfig           Git config (rewrites GitHub https push URLs to ssh)
├── ssh/config          OpenSSH client defaults → ~/.ssh/config
├── nvim/               Neovim config — the bulk of the repo
│   ├── init.lua            → require("edlwang")
│   ├── lazy-lock.json      Plugin lockfile (commit when versions change)
│   └── lua/edlwang/        editor/ (built-in settings) + plugins/ (one per plugin)
├── wezterm/
│   ├── wezterm.lua                     The entire WezTerm config
│   ├── shell-integration.sh            OSC 7 cwd reporting, vendored from upstream
│   └── tmux-testing.md                 Manual test checklist for the command layer
├── sway/config         Linux Sway config → ~/.config/sway/config (or $XDG_CONFIG_HOME/sway/config)
├── sway/file-finder.sh  Fuzzel file finder → installed alongside the Sway config
├── sway/inactive-windows-transparency.py  Window opacity helper → installed alongside the Sway config
├── sway/keybindings.sh Fuzzel keybinding finder → ~/.config/sway/keybindings.sh (or $XDG_CONFIG_HOME/sway/keybindings.sh)
├── sway/power-menu.sh  Fuzzel system menu → ~/.config/sway/power-menu.sh (or $XDG_CONFIG_HOME/sway/power-menu.sh)
├── sway/tree-viewer.sh  Fuzzel Sway tree viewer → installed alongside the Sway config
├── sway/utilities-menu.sh  Fuzzel utilities menu → ~/.config/sway/utilities-menu.sh (or $XDG_CONFIG_HOME/sway/utilities-menu.sh)
├── sway/window-switcher.sh  Fuzzel window switcher → installed alongside the Sway config
├── swaylock/config     Linux swaylock config → ~/.config/swaylock/config (or $XDG_CONFIG_HOME/swaylock/config)
├── fuzzel/fuzzel.ini   Linux Fuzzel config → ~/.config/fuzzel/fuzzel.ini (or $XDG_CONFIG_HOME/fuzzel/fuzzel.ini)
├── fcitx5/conf/waylandim.conf  Linux Fcitx5 Wayland config → ${XDG_CONFIG_HOME:-$HOME/.config}/fcitx5/conf/waylandim.conf
├── waybar/             Linux Waybar config, stylesheet, and helpers → ~/.config/waybar/ (or $XDG_CONFIG_HOME/waybar/)
├── swaync/             Linux SwayNotificationCenter config and stylesheet → ~/.config/swaync/ (or $XDG_CONFIG_HOME/swaync/)
├── nmtui/palette       Linux nmtui colors → ~/.config/nmtui/palette (or $XDG_CONFIG_HOME/nmtui/palette)
├── shared/             Config shared across every agent → symlinked per-agent
│   └── agent-instructions.md   Global instructions → ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md, ~/.gemini/GEMINI.md
├── claude/             Claude Code config → symlinked into ~/.claude
│   ├── settings.json
│   └── statusline.sh   Status line script (mirrors the Codex status_line segments)
├── codex/              Codex prompts and rules → symlinked into ~/.codex
│   ├── prompts/            Custom /prompts:<name> files → ~/.codex/prompts/
│   └── rules/              Starlark command rules (forbids git push) → ~/.codex/rules/
├── gemini/antigravity-cli/  Antigravity config → symlinked into ~/.gemini/antigravity-cli/
│   ├── settings.json
│   └── skills/         Antigravity skills (like scope, scopenext, and dispatch)
├── jai/                jai(1) sandbox config → symlinked into ~/.jai/
│   ├── default.conf        }
│   ├── agents.common       }  Shared agent directives, included by each agent .conf
│   ├── claude.conf         }  Per-jail .conf (defaults) + .jail (mode) → ~/.jai/
│   ├── claude.jail         }  (claude, codex, and agy jails run in strict mode)
│   ├── codex.conf          }
│   ├── codex.jail          }
│   ├── agy.conf            }
│   ├── agy.jail            }
│   ├── default.jail        }
│   └── jairc               Bash functions for jai shells → ~/.jai/.jairc
├── AGENTS.md           Working rules for AI coding agents (points back here)
├── CLAUDE.md           Sources AGENTS.md for Claude Code
└── README.md           You are here
```

## Common tasks

Quick map of "I want to change X" → where to do it. See
[Architecture](#architecture) for the *why* behind each.

| Goal | Where |
| --- | --- |
| Apply shell edits | `source ~/.bashrc` (alias `sbrc`) |
| Diagnose the installation | `./doctor.sh` for desktop, `./doctor.sh --headless` for shared configuration |
| Check repository configuration | `./check.sh` (read-only; syntax, prompt parity, whitelists, and isolated app loading) |
| Add a shell alias | edit `bash_aliases`, then `sbrc` |
| Add a per-machine shell setting | edit `~/.bashrc.local`, then `sbrc` |
| Add a Neovim plugin | drop `nvim/lua/edlwang/plugins/<name>.lua` returning a lazy.nvim spec |
| Add a Neovim settings module | create `editor/<name>.lua` + add a `require` in `editor/init.lua` |
| Enable/configure an LSP server | add a key to the `servers` table in `plugins/lsp-config.lua` |
| Add a formatter | `ensure_installed` in `plugins/lsp-config.lua` + `formatters_by_ft` in `plugins/conform.lua` |
| Add/change a keybinding | `editor/keybinds.lua` (follow the `[bracketed]`-`desc` rule; new groups → `plugins/whichkey.lua`) |
| Change the colorscheme | `plugins/themes.lua` (currently `tokyonight-moon`) |
| Update plugins | `:Lazy` in Neovim, then commit `nvim/lazy-lock.json` |
| Update treesitter parsers | `:TSUpdate` in Neovim |
| Per-machine git name/email | create `~/.gitconfig.local` (see below) |

`doctor.sh` diagnoses the installed environment: commands, versions, optional
features, and symlinks. `check.sh` instead validates the repository files being
edited. Provisioning checks run both modes with temporary homes and mocked
systemd and uv commands. Application checks use temporary home and XDG
directories. The Neovim check loads the core editor modules under `--clean`
so lazy.nvim cannot bootstrap or update plugins. The checks do not update
plugins or tracked files.
An unavailable optional parser or application is reported as `SKIP`, never as a
pass; failures still make the command exit nonzero.

Per-machine overrides managed by these dotfiles use the `.local` suffix and
live beside the installed configs, such as `~/.bashrc.local` for Bash and
`config.local` in the Sway config directory.

## Dependencies

Derived by reading the configs, not by provisioning a clean machine — treat it
as the known set, not a guarantee.

### Install yourself

For desktop setup, install tools before running `init.sh`. For the OpenSSH agent, use the
`openssh-clients` package supplied by Aurora or Fedora Asahi Remix. Run
`./doctor.sh` afterward (and whenever the environment seems incomplete) to check
required commands, the Neovim 0.11 minimum, the Linux clipboard provider,
and every exact symlink installed by `init.sh`. It makes no changes and exits
nonzero only for missing hard requirements or broken required links. Optional
features such as bash-completion, TeX/PDF support, jai, Rust, fzf, Stylua, the
py313 activation script, and eligible generated completions are reported as
warnings.

Use your distribution's package manager for Node.js, npm, ripgrep, fd, fzf, the
tree-sitter CLI, and a clipboard tool (`xclip`/`xsel` on X11, `wl-clipboard` on
Wayland — see the rationale below); **starship** and **uv** via their official
`curl | sh` installers (starship.rs / astral.sh); **Neovim ≥ 0.11** from a
recent build (distro packages are often older — PPA / AppImage / `bob` /
Homebrew) and **WezTerm** natively (binary on `PATH`); the FiraMono Nerd Font
from the [Nerd Fonts release](https://github.com/ryanoasis/nerd-fonts/releases/latest).

- **Aurora** — Homebrew (the standard path on this atomic Fedora image):

  ```bash
  brew install starship uv npm ripgrep fd fzf tree-sitter-cli neovim wl-clipboard
  brew tap wezterm/wezterm-linuxbrew
  brew install --HEAD wezterm/wezterm-linuxbrew/wezterm
  brew install --cask font-fira-mono-nerd-font
  ```

  For the optional agent sandbox
  ([jai](#sandboxing-ai-agents-with-jai-jai)), build jai from source —
  it's not packaged for Aurora. The trick on an atomic image is that
  `/usr/local` is a writable, `/var`-backed path (`/var/usrlocal`), so it's
  the right home for the setuid binary — it survives image updates with no
  `rpm-ostree` layering. Point `./configure` at it explicitly with
  `--prefix=/usr/local`; under the brew build environment the prefix won't
  default there on its own. The base image already has a C++23 compiler
  (`g++`), `make`, and `git`; brew supplies the autotools and pandoc the git
  build needs:

  ```bash
  brew install autoconf automake pandoc
  git clone https://github.com/stanford-scs/jai.git
  cd jai && ./autogen.sh && ./configure --prefix=/usr/local && make
  sudo make install        # installs the setuid-root binary into /usr/local
  sudo systemd-sysusers    # creates the unprivileged `jai` user for strict mode
  ```

What each is for:

- **starship** / **uv** — the prompt and Python tooling (uv builds `~/py313`).
- **Node.js + npm** — Mason's npm-based LSP servers (`pyright`, `jsonls`, `html`)
  and markdown-preview's `npx yarn` build.
- **tree-sitter CLI** — treesitter parser generation.
- **ripgrep (`rg`)** — Telescope `live_grep` / `grep_string`.
- **fd** — speeds up Telescope `find_files`; the package is `fd-find` on both
  Debian/Ubuntu (binary `fdfind`, which Telescope handles) and Fedora (binary
  `fd`).
- **fzf** *(optional)* — install a build that supports `fzf --bash` for
  `bashrc`'s Ctrl-R/Ctrl-T fuzzy shell search (see
  [Shell](#shell-bashrc-bash_aliases)). `doctor.sh` warns if fzf is missing or
  cannot generate the Bash integration.
- **FiraMono Nerd Font** — Neovim's icons (neo-tree, lualine, which-key, fidget)
  and WezTerm glyphs.
- **Neovim ≥ 0.11** — the config uses the `vim.lsp.config` API introduced in 0.11.
- **git** — lazy.nvim uses Git to clone and update Neovim plugins.
- **C compiler (`gcc`/`clang`/`cc`) + `make`** — nvim-treesitter compiles parsers
  from C, and `telescope-fzf-native.nvim` builds with `make`.
- **WezTerm** — the terminal. Install the native executable on `PATH`. See
  [WezTerm](#wezterm-wezterm).
- **Clipboard tool** — `<leader>y` / `<leader>Y` yank to the system clipboard
  (the `"+` register), which needs `xclip`/`xsel` (X11) or `wl-clipboard` (Wayland).
- **bash-completion** *(optional)* — the shell's tab-completion loader. `bashrc`
  sources it and `init.sh` writes per-tool completion files into its completions dir
  for it to lazy-load; without the package those files never load and you fall back
  to bash's default completion.
- **Juliaup** *(optional)* — Julia version manager. See
  [Juliaup setup](#juliaup-setup) for installation with dotfile-managed PATH.
- **TeX distribution + PDF viewer** *(optional)* — only for LaTeX via VimTeX /
  the `texlab` LSP.

### Handled inside Neovim

On first launch, **Mason** auto-installs the LSP servers (`pyright`, `jsonls`,
`html`, `lua_ls`, `rust_analyzer`, `texlab`) and `stylua` declared in
`plugins/lsp-config.lua`. `rust_analyzer` / `texlab` arrive as standalone
binaries but need a Rust toolchain / TeX install to be useful.

## Architecture

### Neovim (`nvim/`)

Entry: `init.lua` → `require("edlwang")`. Everything lives under the personal
namespace `lua/edlwang/`:

- `edlwang/init.lua` sets the leader (`<Space>`, single source of truth) before
  loading `edlwang.editor` (built-in settings) then `edlwang.lazy` (plugins).
- `edlwang/lazy.lua` bootstraps **lazy.nvim** and auto-imports every file in
  `plugins/` via `{ import = "edlwang.plugins" }`.
- `editor/` — one concern per file (`spacing`, `search`, `linenumbers`,
  `windows`, `undo`, `misc`, `diagnostics`, `providers`,
  `keybinds`), each registered in `editor/init.lua`. To add a settings module,
  create the file and add a `require` line there.
- `plugins/` — one plugin per file, each **returning a lazy.nvim spec table**.
  Just dropping a new `plugins/<name>.lua` that returns a spec is enough to
  register it; no central list to edit.

On first launch, the bootstrap clones lazy.nvim's stable branch into Neovim's
data directory. If Git is unavailable, the network cannot reach GitHub, or the
clone does not create its destination, startup stops with a direct bootstrap
error that includes the target path and available Git output. Fix the Git or
network problem and launch Neovim again to retry.

Plugins and tools are managed from inside Neovim:

- `:Lazy` — plugin manager UI (install/update/sync). `nvim/lazy-lock.json` is the
  committed lockfile; commit it when plugin versions change.
- `:Mason` — manage LSP servers / tools. They auto-install from the declarations
  in `plugins/lsp-config.lua`.
- `:TSUpdate` — update treesitter parsers.
- Lua is formatted by **stylua** (no config file → stylua defaults: tabs).
  conform runs it on save; `<leader>cf` formats manually.

#### Keybinding convention

Nearly all keymaps are centralized in `editor/keybinds.lua`, not scattered across
plugin files. Two rules the existing code follows:

1. **`[bracketed]` letters in every `desc`** match the keys pressed, including
   case. For example, `"[c]ode [r]ename"` maps to `<leader>cr`, while
   `"[f]ind [G]it files"` maps to `<leader>fG`. These descriptions appear in
   which-key.
2. Plugin keymaps in `keybinds.lua` `require()` their plugin **lazily inside the
   callback** so the file can load before plugins and lazy-loading still triggers
   on first press.

`[x`/`]x` bracket pairs give consistent next/prev navigation: `[d`/`]d`
(diagnostics), `[c`/`]c` (git hunks, gitsigns), `[q`/`]q` (quickfix list),
`[l`/`]l` (location list), and `[t`/`]t` (todo-comments). The quickfix and
location-list pairs jump only (they don't open the list window) and wrap
around at the ends via `pcall` instead of erroring. `<leader>ft` opens a
Telescope picker over TODO comments (`:TodoTelescope`).

Deliberate exceptions (documented in `keybinds.lua`'s header comment) live with
their plugin instead:

- LSP maps (`gd`, `gr`, `gy`, `<leader>cr`, `<leader>ca`, `K`, …) are
  **buffer-local**, set on `LspAttach` in `plugins/lsp-config.lua`.
- nvim-cmp completion-menu maps (`<C-n>`, `<C-y>`, …) are internal to cmp in
  `plugins/cmp.lua`.
- toggleterm's open mapping (`<leader>tt`) is the plugin's `open_mapping` option.

When adding a leader-prefixed group, also add its label to the `spec` in
`plugins/whichkey.lua` so which-key shows the group name.

#### LSP / completion / formatting stack

`plugins/lsp-config.lua` wires **mason + mason-lspconfig + mason-tool-installer**.
To enable a language server, add a key to the `servers` table (e.g. `gopls = {}`);
it's then auto-installed and configured, with capabilities merged from nvim-cmp.
Per-server overrides (settings/cmd/filetypes) go in that table's value. Add
non-LSP tools (formatters, etc.) to the `ensure_installed` list. Completion is
nvim-cmp (`plugins/cmp.lua`); autoformat is conform (`plugins/conform.lua`, add
filetypes under `formatters_by_ft`). Colorscheme is `tokyonight-moon`.

### WezTerm (`wezterm/`)

One file: `wezterm/wezterm.lua`, returning a table built with
`wezterm.config_builder()`; WezTerm auto-reloads it on save. A few things shape
how it's structured:

- **SSH agent.** `config.mux_enable_ssh_agent = false` lets local panes inherit
  the session's `SSH_AUTH_SOCK`, so closing WezTerm leaves the agent and its
  cached keys available.
- **Two keybinding layers, both feeding `config.keys`.** Terminator-style
  *direct* binds (`Ctrl+Shift+…`, `Alt+hjkl`) are set straight on `config.keys`;
  a **tmux-style command layer** behind a leader prefix (`config.leader` =
  `Ctrl+Space`) is assembled in the `tmux_keys` table and appended at the bottom.
  The prefix is `Ctrl+Space` deliberately so it never collides with tmux's
  `Ctrl+b` — a real tmux can run inside a WezTerm pane (locally or over SSH) with
  both layers live at once.
- **Split directions.** `Ctrl+Shift+E` and the leader `"` split below
  (`SplitVertical`). `Ctrl+Shift+O` and the leader `%` split right
  (`SplitHorizontal`).
- **New splits/tabs open in the current pane's directory.** The split binds use
  `domain = "CurrentPaneDomain"`, but WezTerm only inherits the cwd if the shell
  reports it via the OSC 7 escape sequence each prompt. The distro emitters
  (`vte.sh` / systemd) vary by distribution and get dropped once starship
  owns the prompt, so `bashrc` instead sources WezTerm's own
  `wezterm/shell-integration.sh` (vendored verbatim from
  [upstream](https://github.com/wezterm/wezterm/blob/main/assets/shell-integration/wezterm.sh) —
  refresh with `curl` to that path; it also adds OSC 133 semantic zones and user
  vars). It's sourced **before** starship so its bundled bash-preexec is in place
  for starship to cooperate with (`precmd_functions`) instead of clobbering it.
- **Leader symbol keys (`%` `"` `&` `:` `[` `]` `,`) go through the
  `leader_symbol()` helper.** A bare `{ key = "%" }` matches by physical key
  position and silently fails for shifted symbols; the helper binds by produced
  character (with `mapped:`, and both with and without `SHIFT`, since WezTerm
  versions disagree on whether the shift is reported). Add new symbol binds
  through it, not as plain `{ key = …, mods = L }` entries.

Run tmux inside a WezTerm pane for persistent sessions.

`wezterm/tmux-testing.md` is a manual test checklist for the command layer.

### Sway (`sway/`)

`init.sh` symlinks `sway/config` and the Sway helper scripts listed in
the repository layout. It also links `swaylock/config` and `fuzzel/fuzzel.ini`.
All these paths are under `${XDG_CONFIG_HOME:-$HOME/.config}`.
Setup backs up replaced Sway helper scripts under `sway/` and the swaylock config
under `swaylock/` inside the backup directory.
If `config.local` is missing from the Sway config directory, setup copies
`sway/config.local.example` there. Replace the placeholders in your copy before
loading the Sway config. Re-running setup preserves your local file.

Sway starts the window transparency helper at login. The focused window stays
fully opaque and inactive windows use 85% opacity across workspaces. Desktop
setup prepares the helper's `i3ipc` dependency through `uv` and may download
it. Setup warns and continues if that step fails. `doctor.sh` checks for `uv`
and verifies the installed helper symlink. Sign out of Sway and back in after
setup to start the helper.

Setup also links `fcitx5/conf/waylandim.conf` and backs up any replaced file
under `fcitx5/conf/` in the backup directory. `PersistentVirtualKeyboard=True`
keeps the Fcitx5 virtual keyboard across input-method activations to work
around keyboard-state initialization issues under Sway. Restart Fcitx5
after setup to load the setting.

Sway starts Waybar as its status bar. On Linux, `init.sh` links
`waybar/config.jsonc` to `waybar/config` under `${XDG_CONFIG_HOME:-$HOME/.config}`
because Waybar looks for `config` first. It links `style.css`, `gpu.py`, and
`nightlight.sh` alongside it. Setup backs up any replaced Waybar files under
`waybar/` in the backup directory and preserves neighboring files.

Install `wlsunset` and set `$latitude` and `$longitude` in the installed
`sway/config.local` to use the night light. Sign out of Sway and back in
after running setup so Sway starts the helper. Click the Waybar icon to
cycle through forced day, forced night, and automatic mode. A click requests
a refresh after 100 ms to give `wlsunset` time to log the new mode. Waybar
also checks every two seconds and shows when the night light is unavailable.

`Mod4+grave` opens the Fuzzel system menu with Lock, Suspend, Logout, Reboot,
and Power off. `Mod4+Shift+e` opens the logout confirmation directly. For logout,
reboot, or power off, select **Yes** and press Enter to proceed. **No** is
selected by default, and Escape cancels either menu.

`Mod4+F12` opens the Fuzzel utilities menu.

- **Keybinding finder** searches the shortcuts defined in `sway/config`. Enter
  or Escape closes the finder without running a shortcut.
- **File finder** searches files and directories under your home directory
  using `fd` and opens the selection with `xdg-open`.
- **Sway tree** shows Sway's container tree using `swaymsg` and `jq`.

`Mod4+Tab` opens the Fuzzel window switcher. It uses `jq` to list windows by
workspace and focuses the selected window.

Install `grimshot` to use screenshot mode. Press `Mod4+p`, then `r` for a
region, `w` for the focused window, `m` for the focused monitor, or `a` for
all monitors. These keys copy the capture to the clipboard. Hold Shift with
the capture key to save it to a file, or press Escape to cancel the mode.

Waybar's network module opens `nmtui connect` on left click and `nmtui edit` on
right click. Both launchers pass the installed palette to Newt and NetworkManager
through `NEWT_COLORS_FILE` and `NMT_NEWT_COLORS_FILE`. On Linux, `init.sh` links
`nmtui/palette` under `${XDG_CONFIG_HOME:-$HOME/.config}` and backs up any
replaced palette as `nmtui/palette` inside the backup directory. Install nmtui
separately (the `NetworkManager-tui` package on Fedora).

Sway starts SwayNotificationCenter (`swaync`), which you install separately.
`init.sh` links its `config.json` and `style.css` under
`${XDG_CONFIG_HOME:-$HOME/.config}/swaync` on Linux and backs up replaced files
under `swaync/` in the backup directory. Open the notification center with
`Mod4+Shift+n` or left-click Waybar's notification icon. Right-click toggles
Do Not Disturb and middle-click clears notifications. After editing the
notification configuration or stylesheet, run `swaync-client --reload-config`
or `swaync-client --reload-css`.

`doctor.sh` checks the Sway, swaylock, Fuzzel, Waybar, swaync, and nmtui symlinks
and the optional `wlsunset` command on Linux. `check.sh` validates the
Sway helpers' and night-light helper's shell syntax and the transparency
helper's Python syntax. It also checks the Sway config with a headless backend
when Sway is installed.
Install Sway, swaylock, Fuzzel, and Waybar separately. The Waybar GPU module
uses Python 3 and reads AMD GPU metrics from `/sys/class/drm/card1/device`.
Apply Sway config edits from an active session with `Mod4+Shift+c` (the
configured reload binding).

### Shell (`bashrc`, `bash_aliases`)

- **`~/.profile`** is POSIX shell code for the login environment. It loads
  readable `~/.local/bin/env` and `~/.cargo/env` scripts, then puts existing
  `~/.juliaup/bin`, `~/.local/bin` and `~/.pixi/bin` directories first in that
  order. The shared `~/.shellenv` helper removes prior occurrences of those
  entries. The profile uses the packaged `$XDG_RUNTIME_DIR/ssh-agent.socket`
  when that socket exists and no agent is already configured. It preserves
  SSH-forwarded sockets and explicit agent paths. Shell startup does not start
  an agent.
- **`~/.bash_profile`** runs after `/etc/profile` in a Bash login shell. It
  sources `~/.profile` first and then `~/.bashrc`. Bash gives this file priority
  over `~/.bash_login` and `~/.profile`. Setup leaves any logout file in place.
- **`~/.bashrc`** sources Fedora's `/etc/bashrc` before checking for an
  interactive shell. Fedora runs its `/etc/profile.d/` setup there for
  non-login Bash, including remote commands for which Bash reads
  `~/.bashrc`. The system file guards its own repeated sourcing. The rest of
  the file sets the prompt, history, editor preference, aliases, completion
  and keybindings for interactive Bash. It also adds the Juliaup bin directory
  if present and loads its Bash completions when available. `~/.bashrc.local`
  runs last.
- **The prompt comes from starship** (which you install). `bashrc` runs `starship
  init bash` when it's present, else falls back to a simple, portable `PS1`, so the
  shell stays usable without it.
- **History is flushed to `$HISTFILE` on every prompt, not just at shell exit.**
  Right after the starship block, `bashrc` registers a `_persist_history`
  function (`history -a`) in `precmd_functions` — the same bash-preexec array
  the WezTerm integration and starship share — so history is durable across a
  crash and picked up by newly-opened panes on their next prompt. This is
  deliberately `history -a` only, **not** `history -n`: already-open panes are
  *not* cross-synced, since merging other panes' commands into a live pane's
  history would interleave unrelated sessions into `history`/up-arrow recall.
  Registration is idempotent (guarded against duplicate entries on a
  re-source) and silently skipped if `precmd_functions` isn't available (e.g.
  no WezTerm integration on this machine and starship falls back to plain
  `PROMPT_COMMAND`).
- **`bashrc` loads the Bash integration when `fzf --bash` succeeds and emits a
  script.** `Ctrl-R` fuzzy-searches this shell's own history, and `Ctrl-T`
  inserts a selected file path, using `fd`/`fdfind` for candidates when
  present. `FZF_ALT_C_COMMAND=""` disables fzf's Alt-C binding because it
  would bypass the pushd-backed `cd()` wrapper below. If fzf is missing or
  cannot generate the integration, startup stays quiet and Bash keeps its
  usual bindings.
- `cd` is overridden to use `pushd` (a directory stack); `vdirs` lists it
  newest-first, capped to the top 10 so a long-lived stack stays readable
  (`vdirs N` for the top N, `vdirs all` for the whole stack).
- The `pyenv` alias activates the `~/py313` uv venv created by `init.sh`.
  `svenv` activates `.venv/bin/activate` by default or reads `bin/activate` under
  the directory you pass it.
- **Tool completions are generated at install time, not eval'd at startup.**
  `init.sh`'s `setup_completions` writes each tool's bash completion (uv, uvx,
  pixi, rustup, cargo) to `~/.local/share/bash-completion/completions/<cmd>`,
  where bash-completion lazy-loads it on the first TAB for that command — so
  there's no shell-startup cost (uv's script alone is ~10k lines). Each file is
  gated on its command existing (an absent tool generates nothing), and the
  `cargo` file is emitted by `rustup`. The files don't auto-update — re-run
  `init.sh` to refresh them after a tool upgrade.
- `gitconfig` rewrites `https://github.com/` push URLs to SSH
  (`git@github.com:`).

### Juliaup setup

Juliaup is optional. For a new installation, use its default install location
and disable shell startup file modifications, since those files are managed by
this repository:

```bash
curl -fsSL https://install.julialang.org | sh -s -- --add-to-path=no
```

For an existing Juliaup installation, disable automatic PATH management with
`juliaup config modifypath false`. This removes any Juliaup-managed blocks in
shell startup files. Apply the dotfiles with `source ~/.bashrc` and verify with
`juliaup config modifypath` and `julia --version`.

If a fresh installation has not generated Bash completions, create the file
that `bashrc` loads:

```bash
mkdir -p "$HOME/.julia/juliaup/completions"
juliaup completions bash > "$HOME/.julia/juliaup/completions/bash.sh"
source ~/.bashrc
```

See the [Juliaup documentation](https://github.com/JuliaLang/juliaup) for
installation options and version management.

### Desktop session and SSH agent

With greetd's default `source_profile = true`, the login command receives
the environment from `/etc/profile` and `~/.profile`. Sway, programs launched
with its `exec` bindings, Fuzzel, and local WezTerm processes inherit it.
Keep machine-specific Sway settings in `config.local`.

The existing Sway include for `/etc/sway/config.d/*` lets Fedora's
`sway-systemd` integration import Wayland and desktop variables into the user
manager. The agent socket comes from a separate source. Systemd reads
`~/.config/environment.d/ssh-agent.conf` at user-manager startup and reload,
expands `XDG_RUNTIME_DIR`, and exports the local socket to its services.
This file takes effect independently of the compositor and of forwarded
agents in SSH shells. For a custom config directory, set `XDG_CONFIG_HOME`
before the user manager starts or reloads. See the
[systemd environment.d documentation](https://www.freedesktop.org/software/systemd/man/latest/environment.d.html).

On Plasma, Fedora's `/etc/xdg/plasma-workspace/env/ssh-agent.sh`, where
installed, supplies the same fallback if the login environment has no agent.
Select Plasma from the greeter when you need the fallback desktop.

### SSH client config (`ssh/`)

`init.sh` symlinks `ssh/config` to `~/.ssh/config` and backs up an existing
config under `~/dotfiles_backup_<timestamp>_<suffix>/ssh/`. It sets `~/.ssh` to mode
`0700` and removes group and other write access from the shared config. Its
control sockets live directly in `~/.ssh` under `control-%C`. Only the shared
client config is tracked under `ssh/`.

Keep host aliases and private SSH options in `~/.ssh/config.local`. If setup
backed up your previous SSH config, review it for machine-specific settings
to carry over. OpenSSH reads the optional include before the shared `Host *`
defaults, which cache a key for one hour after first use and keep a multiplexed connection
open for ten minutes after its last session closes. Agent forwarding is off
by default. Keep private keys, known hosts and sockets in your private SSH
directory.

On a shared home filesystem, `%C` includes the local hostname in its hash,
which separates clients on distinctly named login nodes. The filesystem still
has to support Unix sockets, identical local hostnames can produce the same
name, and a deep home path can exceed the socket path limit. The home can also
retain stale sockets after a client exits abnormally. If multiplexing is
unsuitable, add these defaults at the end of `~/.ssh/config.local` on the
machine where the client runs. Review any earlier host-specific settings,
since OpenSSH uses the first value it finds. For a single command, use
`ssh -S none HOST`. A `Host` match identifies the destination.
See the [OpenSSH client manual](https://man.openbsd.org/ssh_config).

```sshconfig
Host *
    ControlMaster no
    ControlPath none
    ControlPersist no
```

On the desktop, the distribution provides `ssh-agent.socket` and
`ssh-agent.service` in `openssh-clients`. The socket listens at
`$XDG_RUNTIME_DIR/ssh-agent.socket` and starts the agent on demand. If setup
could not enable it, run
`systemctl --user enable --now ssh-agent.socket` from a regular local login.
Aurora and Fedora Asahi Remix 45 ship the socket with the same path.
Headless setup leaves agent management to the existing session. A forwarded or
locally configured agent remains available when supplied by that session.

### Fresh-login checks

1. After setup, choose **Sway** in tuigreet and sign in. To check a program
   launched by Sway itself, run this from a terminal in the session and read
   the file after the command executes.

   ```bash
   swaymsg exec 'printf "%s\n" "$SSH_AUTH_SOCK" > "$XDG_RUNTIME_DIR/dotfiles-sway-agent"'
   cat "$XDG_RUNTIME_DIR/dotfiles-sway-agent"
   ```

2. Launch WezTerm with the Sway keybinding. Check the prompt, history search,
   completion, and directory stack (`cd` then `vdirs`). Check the socket in
   the pane with `printf '%s\n' "$SSH_AUTH_SOCK"`. Expect
   `$XDG_RUNTIME_DIR/ssh-agent.socket` for the packaged agent.
3. Run `bash -lc 'printf "%s\n" "$SSH_AUTH_SOCK"; command -v wezterm'`.
   Check that the login shell sees the same agent and can find the terminal.
4. Run `bash -c '. "$HOME/.bashrc"; printf "%s\n" non-interactive-ok'`.
   The marker should be the only output. An ordinary `bash -c` inherits the
   environment of its caller. Explicitly sourcing the rc file exercises the
   branch used when Bash reads it for remote commands.
5. Launch WezTerm from Fuzzel and compare the socket. To check the launched
   program directly, you can select a temporary desktop entry with the
   following contents. Save it as
   `${XDG_DATA_HOME:-$HOME/.local/share}/applications/dotfiles-agent-check.desktop`
   and replace `RUNTIME_DIR` with the value of `$XDG_RUNTIME_DIR`. After
   launching the entry, read `$XDG_RUNTIME_DIR/dotfiles-fuzzel-agent` and
   remove the desktop entry.

   ```ini
   [Desktop Entry]
   Type=Application
   Name=Dotfiles agent check
   Exec=/bin/sh -c "printenv SSH_AUTH_SOCK > 'RUNTIME_DIR/dotfiles-fuzzel-agent'"
   ```

6. Check the user manager and a disposable user service.

   ```bash
   systemctl --user show-environment | sed -n '/^SSH_AUTH_SOCK=/p'
   systemd-run --user --wait --pipe --quiet /usr/bin/printenv SSH_AUTH_SOCK
   ```

7. Run `systemctl --user is-enabled ssh-agent.socket`,
   `systemctl --user status ssh-agent.socket`, and `ssh-add -l`. An empty
   identity list is normal before first use. If the manager is missing the
   variable, check the installed link, then run
   `systemctl --user daemon-reload` and repeat the user-service check.
   If the shell points to a missing socket, check `test -S "$SSH_AUTH_SOCK"`
   and where the path came from before changing it. A forwarded socket
   belongs to the SSH connection that created it. Use `ssh -G github.com`
   to inspect effective options, including any local `IdentityAgent`
   override. Keep that output and key fingerprints local.
8. When you are ready to authenticate, run `ssh -S none -T git@github.com`
   with a configured GitHub key. If the key was absent from the agent,
   `ssh-add -l` should list it afterward. Repeat the SSH command within the
   cache lifetime and check that it uses the key without another passphrase
   prompt. GitHub can report successful authentication and still return a
   nonzero exit status because it offers no shell.
9. Close and reopen WezTerm without leaving the desktop session. Check the
   socket and the cached identity again.
10. On a later login, select **Plasma** where installed. Check the terminal
    socket, `ssh-add -l`, and the systemd user-service probe.
11. Repeat on Fedora Asahi Remix. Use
    `rpm -ql openssh-clients | grep '/ssh-agent.socket$'` to verify the
    installed unit and check that `sway-systemd` provides the expected
    integration if using Sway.

### Shared agent instructions (`shared/`)

The global instructions are **one source of truth** for every agent:
`shared/agent-instructions.md` holds the working preferences (correctness-first,
verify-before-claiming, the Git rules) that Claude Code, Codex, and Antigravity
all read. They were byte-identical across the three tools, so rather than keep
three copies in sync, `init.sh` symlinks this one file into each agent's home
under the name that tool expects — `~/.claude/CLAUDE.md` for Claude,
`~/.codex/AGENTS.md` for Codex, `~/.gemini/GEMINI.md` for Antigravity (note:
Antigravity reads global rules from `~/.gemini/GEMINI.md`, *not* from
`AGENTS.md` inside its app-data dir). **Edit working preferences here** and every
agent picks up the change on its next run. Because the one file is read verbatim
by all three tools, keep its wording tool-agnostic — no
"Claude"/"Codex"/"Antigravity"-specific phrasing. The per-tool dirs below hold
only genuinely tool-specific config (settings, prompts/skills, rules). `shared/`
sits
outside the per-tool `.gitignore` deny blocks, so files there are tracked
normally.

One rule here has a subtlety worth flagging: the Git section requires commit
attribution to **name the model that actually did the work**, read from the
agent's own system prompt. A *dispatched* subagent can't always identify its own
model that way (gemini flash under Antigravity guessed wrong), so the
`dispatch` command/skill (in all three tools) tells the dispatcher to hand the
subagent the model it was dispatched at — otherwise the attribution in its
commits is a guess.

### Claude Code config (`claude/`)

Default Claude Code config lives in `claude/`. Setup links the entries listed
in `dotfile_links.sh` into `~/.claude/`. Keep credentials, history, sessions,
and other runtime files in the local Claude home.

`.gitignore` allows the tracked config types explicitly. To add a top-level
config, add the file, whitelist it with `!claude/<name>` and, for a directory,
`!claude/<name>/**`, then add its source and destination to `dotfile_links.sh`.

**Status line.** `claude/settings.json` points `statusLine` at
`~/.claude/statusline.sh`, a script that reads the [status-line JSON][statusline]
on stdin and prints a colored single-line bar. It deliberately mirrors the
segment layout of the Codex `status_line` array, which users can set in their
[local Codex TOML](#codex-config-codex). It shows the model with reasoning effort,
current dir, project name, git branch, context used/remaining, and the 5-hour and
weekly rate limits. Codex renders those from a built-in declarative segment list;
Claude Code has no equivalent and only runs a script, so the Codex segments Claude
does not expose on stdin (the live `reasoning` summary, `run-state`,
`permissions`, `approval-mode`, `task-progress`) are simply omitted. The 5-hour
and weekly segments go one step further than Codex: Claude's JSON includes each
window's `resets_at`, so they append a reset countdown and clock time (e.g.
`5h 24% ↻ 2h14m (2:58pm)`) — something Codex holds internally but does not render
([openai/codex#24080](https://github.com/openai/codex/issues/24080)). Because it
is a script rather than a shared segment vocabulary, the two are kept in sync by
hand, not byte-identical.

[statusline]: https://code.claude.com/docs/en/statusline

The `claude/commands/` entry installs a directory symlink at
`~/.claude/commands`. Setup first backs up any existing directory at that path.
Use directory links for config managed in the repository and keep directories
written by Claude or its plugins in the local Claude home.

### Codex config (`codex/`)

`init.sh` installs `prompts/` (custom `/prompts:<name>` commands), `rules/`,
and the [shared agent instructions](#shared-agent-instructions-shared) into
`~/.codex/`. Git tracks the prompts and rules in `codex/`. Codex settings such
as the model, reasoning effort, and status line live in the local
`~/.codex/config.toml` or the optional local `~/.codex/dotfiles.config.toml`
profile. Codex also stores project trust and other runtime state in its base
config. Each home, including the [Codex jail](#sandboxing-ai-agents-with-jai-jai),
keeps its own TOML settings and login.

The `codex` shell function and jailed `jaico` launcher in `bash_aliases` select
`--profile dotfiles` for runtime commands. Codex uses its base settings when
that local profile file is absent. An explicit `-p` or `--profile` takes
precedence, and administrative commands such as `doctor`, `login`, and `update`
pass through as given. Use `command codex` to launch the executable directly.

The `scope` and `scopenext` prompts recommend an available exact model ID and
reasoning effort based on the task. `rules/no-push.rules` forbids `git push`
when Codex checks a command for escalation, and the shared `AGENTS.md` contains
the same instruction.

### Antigravity config (`gemini/antigravity-cli/`)

Setup links the listed entries from `gemini/antigravity-cli/` into
`~/.gemini/antigravity-cli/`. To add a top-level config, whitelist it in
`.gitignore` and add its link to `dotfile_links.sh` as for
[Claude Code](#claude-code-config-claude). Antigravity reads global rules from
`~/.gemini/GEMINI.md`, which links to
[`shared/agent-instructions.md`](#shared-agent-instructions-shared). Setup also
provides the legacy `AGENTS.md` link in the Antigravity app directory.

`settings.json` carries the theme, default model, and a `permissions.deny` rule
for `command(git push)` — the direct analog to Claude's `permissions.deny`, since
Antigravity uses the same allow/deny command-permission model (deny wins over
allow). `GEMINI.md` keeps the "never push" instruction as a back-stop.

**Authoring skills.** Antigravity skills work differently from Claude's
`commands/` and Codex's `prompts/`: the CLI auto-loads a `skills/<name>/SKILL.md`
when it semantic-matches the user's intent against the frontmatter `description`,
so there is **no `$ARGUMENTS` substitution** to receive a typed target. Write the
`description` to be trigger-oriented (include example phrases — it's the router's
only signal), give the body an H1 title, and have the instructions derive the
target from the user's request rather than a placeholder. Keep each under ~500
words. The bundled `scope`/`scopenext`/`dispatch` skills mirror the Claude/Codex
commands of the same name, adapted to this model. Note the CLI reads global skills from
`~/.gemini/antigravity-cli/skills/`, which is distinct from the Antigravity IDE's
`~/.gemini/config/skills/` — if a future release unifies them, revisit this path.

### Sandboxing AI agents with jai (`jai/`)

[jai](https://jai.scs.stanford.edu/) is a lightweight sandbox for AI agents:
`jai cmd` runs `cmd` with the current directory (and below) writable, the rest of
the filesystem read-only, and sensitive files masked. The `jai/` dir holds the
per-jail config that `init.sh`'s
`setup_dotfiles` symlinks into `~/.jai/` (each file as `~/.jai/<name>`, except
`jairc` → `~/.jai/.jairc`). Adding a new jail is drop-in: a new
`<name>.conf`/`<name>.jail` pair in `jai/` is picked up by that symlink loop with
no `init.sh` edit.

The **`claude` jail** runs Claude Code in **strict mode** (`claude.jail`): under
the unprivileged `jai` user, with an empty but *persistent* home at
`~/.jai/claude.home`, the working directory mapped in read-write, and everything
else read-only. `claude.conf` names the jail and includes `agents.common` — the
shared file (factored out because all three agent `.conf`s carried it verbatim)
that exposes the dotfiles repo **read-only** (`rdir dotfiles`) so the symlinked
configs resolve inside, and prepends the jail's `~/.local/bin` to `PATH` so the
in-jail `claude` binary is found. Read-only is deliberate: `dir` would grant
read-**write**, letting a jailed agent launched from any directory rewrite
`bashrc`, `init.sh`,
`claude/settings.json`, or `shared/agent-instructions.md` — files that run
*unjailed* in your next session, a persistence/escape path that defeats strict
mode. When you actually want to edit the dotfiles from inside a jail, launch it
writable with `jaicl -d dotfiles` (grants read-write regardless of cwd). Note
both `-d` and `-x` take a mandatory directory argument — omitting it (bare
`jaicl -d`/`jaicl -x`) is a usage error, not a shortcut. Config that Claude
itself persists (model, effort)
lands in the jail-home `~/.claude.json`, not the repo, so routine use is
unaffected.

The **`codex` jail** (`codex.jail`) applies the same strict-mode recipe to
OpenAI Codex, with a persistent home at `~/.jai/codex.home`. `codex.conf` mirrors
`claude.conf` — the same `agents.common` include (`rdir dotfiles` plus
`~/.local/bin` on `PATH`) — since Codex's
standalone installer lands the binary in `~/.local/bin` and keeps its package and
state under `~/.codex`, both inside the jail's own home. Run `init.sh` inside
the jail to link the repository's [Codex prompts, rules, and shared
instructions](#codex-config-codex). The jail uses its own TOML settings and
credentials under `~/.jai/codex.home/.codex`. The working directory's `.git` stays
writable (inherited from the read-write cwd, not downgraded), so Codex can commit.

The **`agy` jail** (`agy.jail`) applies the strict-mode recipe to Google
Antigravity, with a persistent home at `~/.jai/agy.home`. `agy.conf` mirrors the
others, including the same `agents.common` (`rdir dotfiles` plus `~/.local/bin` on
`PATH`, where the CLI installer puts `agy`).

The git push deny rules in `claude/settings.json`, `codex/rules/no-push.rules`,
and `gemini/antigravity-cli/settings.json` are convenience guardrails (they don't
catch aliases, `sh -c "git push"`, or flag-separated variants); the actual
security boundary is the jail itself — no push credentials in the jail home.

**One-time setup.** Because a strict jail starts with an empty home, the agent
has to be installed *into* the jail, and the dotfiles symlinked *inside* it as
well as outside — running `init.sh` in the jail recreates `~/.claude/CLAUDE.md`,
`settings.json`, `~/.bashrc`, the `~/.config/{nvim,wezterm}` links, etc. in the
jail's own home (all pointing back at the `rdir dotfiles`-exposed repo), which is
why the `.conf` files don't need to grant your real `~/.claude` or `~/.config`.
First [install jai](#dependencies) itself (a setuid-root binary; on Aurora,
build it from source per the [Aurora](#install-yourself) install block), then,
for each agent you want to sandbox:

1. **Install the agent into its jail** — pipe the official installer through jai
   so the binary lands in the jail's home, not your real one. Both installers
   default to `~/.local/bin`, which each `.conf` puts on `PATH`:

   ```bash
   # Claude Code → ~/.jai/claude.home/.local/bin
   curl -fsSL https://claude.ai/install.sh | jai -D -mstrict -j claude bash

   # Codex → ~/.jai/codex.home/.local/bin (package + state under ~/.codex)
   curl -fsSL https://chatgpt.com/codex/install.sh | jai -D -mstrict -j codex sh

   # Antigravity → ~/.jai/agy.home/.local/bin
   curl -fsSL https://antigravity.google/cli/install.sh | jai -D -mstrict -j agy bash
   ```

   (`-D` withholds the current directory, `-mstrict` matches the jail's mode,
   `-j <name>` names the jail. The install targets the jail home even without
   `-C <name>`, because `-j`/`-mstrict` alone select it.)

2. **Run `init.sh` outside the jail** — the normal [Quickstart](#quickstart)
   step. This creates the `~/.jai/*.conf`/`*.jail` symlinks so `jai claude` /
   `jai codex` / `jai agy` resolve this config, and links your configurations,
   `~/.bashrc`, etc.:

   ```bash
   bash ~/dotfiles/init.sh
   ```

3. **Run `init.sh` again inside each jail**, so the jail's empty home gets the
   same symlinks and the agent sees your config:

   ```bash
   cd ~/dotfiles && jai -C claude ./init.sh
   cd ~/dotfiles && jai -C codex ./init.sh
   cd ~/dotfiles && jai -C agy ./init.sh
   ```

Then launch an agent in the sandbox with `jai claude` (alias `jaicl`), `jaico`
(equivalent to `jai codex --profile dotfiles`), or `jai agy` (alias `jaiag`) from
any project directory. Unlike `jaico`, a direct `jai codex` invocation does not
inject the profile. `jai -C <name>` opens a shell with the same permissions,
handy for inspecting exactly what the agent can see.

## Optional per-machine git identity

`gitconfig` ends with `[include] path = ~/.gitconfig.local`. Create that
untracked file to override the committed name/email on a given machine.
