# WezTerm local keybinding test plan

A checklist for the tmux-style pane and tab shortcuts in `wezterm.lua`.

- **Prefix (leader):** `Ctrl+Space`. Press and release it, then press the
  command key (a 2 s window). Notation below: `<prefix> %` means
  `Ctrl+Space` then `%`.
- `tmux`'s own prefix `Ctrl+b` is **never** bound by WezTerm, so it always passes
  straight through to a real tmux (local or over SSH).

> Reload after editing `wezterm.lua`: it auto-reloads on save
> (`automatically_reload_config`), or relaunch WezTerm.

---

## 1. Splits

| Steps | Expected |
| --- | --- |
| `<prefix> %` | New pane **to the right** (WezTerm `SplitHorizontal`) |
| `<prefix> "` | New pane **below** (WezTerm `SplitVertical`) |

Cross-check the direct split shortcuts:

| Steps | Expected (identical to above) |
| --- | --- |
| `Ctrl+Shift+O` | New pane to the right |
| `Ctrl+Shift+E` | New pane below |

Quick way to label panes while testing:

```sh
echo "pane $$ — $(hostname) — $(pwd)"
```

---

## 2. Pane navigation, zoom, rotate, resize

Set up a grid first: `<prefix> %` then `<prefix> "` (you now have 3 panes).

| Steps | Expected |
| --- | --- |
| `<prefix> h` / `j` / `k` / `l` | Focus moves Left / Down / Up / Right |
| `<prefix> ←` / `↓` / `↑` / `→` | Same as hjkl |
| `<prefix> o` | Focus cycles to the next pane |
| `<prefix> z` | Active pane zooms to fill the tab; repeat to unzoom |
| `<prefix> Space` | Panes rotate clockwise within the tab |
| `<prefix> x` | Prompts, then closes the active pane |

**Resize sub-mode** (sticky — no need to re-press the prefix between presses):

| Steps | Expected |
| --- | --- |
| `<prefix> r` | Enter resize mode |
| `h` `h` `j` `k` `l` … | Active pane border moves 2 cells per press, repeatedly |
| `Esc` or `q` | Leave resize mode |

---

## 3. Windows (≈ WezTerm tabs)

| Steps | Expected |
| --- | --- |
| `<prefix> c` | New tab |
| `<prefix> n` / `<prefix> p` | Next / previous tab |
| `<prefix> 1` … `<prefix> 9`, `<prefix> 0` | Jump to tab N (0-indexed: `1` = 2nd tab) |
| `<prefix> w` | Tab navigator (fuzzy list of tabs) |
| `<prefix> ,` | Prompt for a new tab title; typing + Enter renames the tab |
| `<prefix> &` | Prompts, then closes the current tab |

---

## 4. Copy mode, paste, command palette

| Steps | Expected |
| --- | --- |
| `<prefix> [` | Enter copy mode; navigate with `hjkl`/arrows, `v`/`Space` to select, `y`/`Enter` to copy, `Esc`/`q` to exit |
| `<prefix> ]` | Pastes the clipboard into the active pane |
| `<prefix> :` | Opens the WezTerm command palette |

Paste round-trip:

```sh
printf 'copy-me-%s\n' "$RANDOM"   # select it in copy mode (y), then <prefix> ]
```

---

## 5. Prefix passthrough

| Steps | Expected |
| --- | --- |
| `<prefix> <prefix>` (`Ctrl+Space` then `Ctrl+Space`) | Sends a literal `Ctrl+Space` to the program in the pane (recovers readline `set-mark`, etc.) |

---

## 6. tmux alongside WezTerm

On a machine with tmux, or after SSHing into a server that has it:

```sh
tmux new -s test
```

| Steps | Expected |
| --- | --- |
| `Ctrl+b c` | tmux creates a window (WezTerm did **not** intercept `Ctrl+b`) |
| `Ctrl+b %` / `Ctrl+b "` | tmux splits |
| `Ctrl+b d` | tmux detaches; `tmux attach -t test` brings it back |
| `<prefix> c` (Ctrl+Space) | Still makes a **WezTerm** tab around tmux — both layers coexist |

The tmux shortcuts also apply over SSH. The WezTerm leader controls the local
GUI in either case.

---

## Troubleshooting

- **Symbol keys (`%` `"` `&` `:` `[` `]` `,`) do nothing after the prefix.**
  WezTerm matches bare `key = "%"` by *physical position*, so shifted symbols
  never match. They're bound with the `mapped:` prefix (match by produced
  character) and the shifted ones with and without `SHIFT`. If a new symbol
  binding misbehaves, add it via `leader_symbol(...)` in `wezterm.lua`, not as a
  plain `{ key = "...", mods = L }` entry.
- **Letters/digits work but symbols don't** is the signature of the above; if
  *nothing* after `Ctrl+Space` works, the leader itself isn't firing — check that
  `config.leader` loaded (look for errors via `<prefix> :` → "Show Debug
  Overlay", or run `wezterm` from a terminal to see config errors).

## Quick checklist

- [ ] `<prefix> %` / `"` split right / below (match `Ctrl+Shift+O` / `E`)
- [ ] `<prefix> h/j/k/l` and arrows move focus; `o` cycles
- [ ] `<prefix> z` zoom; `<prefix> Space` rotate; `<prefix> x` close pane
- [ ] `<prefix> r` resize mode is sticky; `Esc`/`q` exits
- [ ] `<prefix> c` / `n` / `p` / `1-9,0` / `w` / `,` / `&` tab ops
- [ ] `<prefix> [` copy, `<prefix> ]` paste, `<prefix> :` palette
- [ ] `<prefix> <prefix>` sends literal `Ctrl+Space`
- [ ] `Ctrl+b` reaches real tmux untouched (local or SSH)
