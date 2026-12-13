#!/usr/bin/env bash

# Read-only repository smoke checks. Temporary application state is removed on exit.

set -u

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$ROOT" || exit 1

passes=0
failures=0
skips=0
tmp_dir=

cleanup() {
	if [[ -n $tmp_dir ]]; then
		rm -rf -- "$tmp_dir"
	fi
}
# Clean up exactly once, from the EXIT trap. On a signal, exit (rather than
# running cleanup directly and letting the script resume with tmp_dir deleted)
# so the EXIT handler fires and removes the directory a single time.
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM

pass() {
	printf 'PASS  %s\n' "$1"
	passes=$((passes + 1))
}

fail() {
	printf 'FAIL  %s\n' "$1"
	failures=$((failures + 1))
}

skip() {
	printf 'SKIP  %s\n' "$1"
	skips=$((skips + 1))
}

run_quiet() {
	local label=$1
	shift
	local output
	if output=$("$@" 2>&1); then
		pass "$label"
	else
		fail "$label"
		if [[ -n $output ]]; then
			printf '%s\n' "$output" | sed 's/^/      /'
		fi
	fi
}

tracked_files() {
	git ls-files "$@"
}

check_shell() {
	run_quiet "POSIX profile syntax" sh -n profile
	run_quiet "POSIX shell helper syntax" sh -n shellenv
	local file failed=0
	while IFS= read -r file; do
		case $file in
			*.sh | bashrc | bash_aliases | bash_profile | shellenv)
				if ! bash -n "$file"; then
					printf '      invalid shell syntax: %s\n' "$file"
					failed=1
				fi
				;;
		esac
	done < <(tracked_files)
	if ((failed)); then fail "shell syntax"; else pass "shell syntax"; fi
}

check_lua() {
	local file output failed=0
	if ! command -v nvim >/dev/null 2>&1; then
		skip "Lua syntax (Neovim unavailable)"
		return
	fi
	while IFS= read -r file; do
		if ! output=$(CHECK_FILE="$ROOT/$file" nvim --clean --headless -u NONE \
			-c 'lua local chunk, message = loadfile(vim.env.CHECK_FILE); if not chunk then io.stderr:write(message .. "\n"); vim.cmd("cquit") end' \
			-c 'quitall!' 2>&1); then
			printf '      invalid Lua syntax: %s\n' "$file"
			[[ -n $output ]] && printf '%s\n' "$output" | sed 's/^/      /'
			failed=1
		fi
	done < <(tracked_files '*.lua')
	if ((failed)); then fail "Lua syntax"; else pass "Lua syntax"; fi
}

check_json() {
	local file output failed=0
	if ! command -v python3 >/dev/null 2>&1 || ! python3 -c 'import json' >/dev/null 2>&1; then
		skip "JSON syntax (Python json unavailable)"
		return
	fi
	while IFS= read -r file; do
		if ! output=$(python3 -m json.tool "$file" 2>&1 >/dev/null); then
			printf '      invalid JSON: %s\n' "$file"
			[[ -n $output ]] && printf '%s\n' "$output" | sed 's/^/      /'
			failed=1
		fi
	done < <(tracked_files '*.json')
	if ((failed)); then fail "JSON syntax"; else pass "JSON syntax"; fi
}

check_waybar() {
	# Neovim 0.12 added comment support to its JSON decoder.
	if nvim --clean --headless -u NONE -i NONE \
		-c 'if !has("nvim-0.12") | cquit | endif' -c 'quitall!' >/dev/null 2>&1; then
		run_quiet "Waybar JSONC syntax" nvim --clean --headless -u NONE -i NONE \
			-c 'lua
				local ok, err = pcall(function()
					local config = table.concat(vim.fn.readfile("waybar/config.jsonc"), "\n")
					vim.json.decode(config, { skip_comments = true })
				end)
				if not ok then io.stderr:write(err .. "\n"); vim.cmd("cquit") end' \
			-c 'quitall!'
	else
		skip "Waybar JSONC syntax (Neovim 0.12 or newer unavailable)"
	fi
	if command -v python3 >/dev/null 2>&1; then
		run_quiet "Waybar GPU helper syntax" python3 -c \
			'from pathlib import Path; path = Path("waybar/gpu.py"); compile(path.read_bytes(), str(path), "exec")'
	else
		skip "Waybar GPU helper syntax (Python 3 unavailable)"
	fi
	run_quiet "Waybar night-light helper syntax" bash -n waybar/nightlight.sh
}

check_toml() {
	local file output failed=0
	if ! command -v python3 >/dev/null 2>&1 || ! python3 -c 'import tomllib' >/dev/null 2>&1; then
		skip "TOML syntax (Python tomllib unavailable)"
		return
	fi
	while IFS= read -r file; do
		if ! output=$(python3 -c 'import pathlib, sys, tomllib; tomllib.loads(pathlib.Path(sys.argv[1]).read_text())' "$file" 2>&1); then
			printf '      invalid TOML: %s\n' "$file"
			[[ -n $output ]] && printf '%s\n' "$output" | sed 's/^/      /'
			failed=1
		fi
	done < <(tracked_files '*.toml')
	if ((failed)); then fail "TOML syntax"; else pass "TOML syntax"; fi
}

check_prompt_parity() {
	local name file failed=0
	local names
	names=$({
		tracked_files 'claude/commands/*.md' | sed -n 's#^claude/commands/\([^/]*\)\.md$#\1#p'
		tracked_files 'codex/prompts/*.md' | sed -n 's#^codex/prompts/\([^/]*\)\.md$#\1#p'
		tracked_files 'gemini/antigravity-cli/skills/*/SKILL.md' | sed -n 's#^gemini/antigravity-cli/skills/\([^/]*\)/SKILL\.md$#\1#p'
	} | sort -u)
	while IFS= read -r name; do
		[[ -z $name ]] && continue
		for file in "claude/commands/$name.md" "codex/prompts/$name.md" \
			"gemini/antigravity-cli/skills/$name/SKILL.md"; do
			if ! git ls-files --error-unmatch "$file" >/dev/null 2>&1; then
				printf '      missing prompt-family member: %s\n' "$file"
				failed=1
			fi
		done
	done <<< "$names"
	if ((failed)); then fail "mirrored prompt families"; else pass "mirrored prompt families"; fi
}

check_whitelists() {
	local root path kind line member failed=0 member_failed
	for root in claude codex gemini/antigravity-cli; do
		while IFS= read -r path; do
			kind=${path#"$root"/}
			kind=${kind%%/*}
			if [[ $path == "$root/$kind" ]]; then
				line="!$root/$kind"
				if ! grep -Fqx -- "$line" .gitignore; then
					printf '      missing .gitignore whitelist: %s\n' "$line"
					failed=1
				fi
			else
				# Git re-includes a directory with or without a trailing slash;
				# accept either so a valid, working .gitignore never fails here.
				if ! grep -Fqx -- "!$root/$kind/" .gitignore &&
					! grep -Fqx -- "!$root/$kind" .gitignore; then
					printf '      missing .gitignore whitelist: !%s/ (or !%s)\n' \
						"$root/$kind" "$root/$kind"
					failed=1
				fi
				if ! grep -Fqx -- "!$root/$kind/**" .gitignore; then
					member_failed=0
					while IFS= read -r member; do
						if ! grep -Fqx -- "!$member" .gitignore; then
							printf '      missing .gitignore whitelist: !%s (or !%s/**)\n' \
								"$member" "$root/$kind"
							member_failed=1
						fi
					done < <(tracked_files "$root/$kind/**")
					((member_failed)) && failed=1
				fi
			fi
		done < <(tracked_files "$root/**" | awk -F/ -v root="$root" '!seen[$1 FS $2 FS (root ~ /\// ? $3 : "")]++')
	done
	if ((failed)); then fail ".gitignore config whitelists"; else pass ".gitignore config whitelists"; fi
}

ensure_tmp_dir() {
	if [[ -z $tmp_dir ]]; then
		tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-check.XXXXXX" 2>/dev/null) || return 1
	fi
}

check_sway() {
	if command -v python3 >/dev/null 2>&1; then
		run_quiet "Sway transparency helper syntax" python3 -c \
			'from pathlib import Path; path = Path("sway/inactive-windows-transparency.py"); compile(path.read_bytes(), str(path), "exec")'
	else
		skip "Sway transparency helper syntax (Python 3 unavailable)"
	fi
	if ! command -v sway >/dev/null 2>&1; then
		skip "Sway config validation (Sway unavailable)"
	elif ! ensure_tmp_dir; then
		skip "Sway config validation (temporary isolation directory unavailable)"
	else
		mkdir -m 700 "$tmp_dir/sway-runtime"
		run_quiet "Sway config validation" env HOME="$tmp_dir/sway-home" \
			XDG_CONFIG_HOME="$tmp_dir/sway-config" XDG_RUNTIME_DIR="$tmp_dir/sway-runtime" \
			WLR_BACKENDS=headless WLR_RENDERER=pixman sway --validate --config "$ROOT/sway/config"
	fi
}

check_provisioning() {
	if ! ensure_tmp_dir; then
		fail "Provisioning (temporary isolation directory unavailable)"
		return
	fi
	run_quiet "Isolated desktop and headless provisioning" bash tests/provisioning.sh "$tmp_dir"
	if command -v python3 >/dev/null 2>&1; then
		run_quiet "Login SSH agent selection" python3 tests/ssh-agent.py "$tmp_dir" "$ROOT"
	else
		skip "Login SSH agent selection (Python 3 unavailable)"
	fi
	if command -v ssh >/dev/null 2>&1; then
		run_quiet "Shared SSH client configuration" check_ssh_config
	else
		skip "Shared SSH client configuration (OpenSSH unavailable)"
	fi
}

check_ssh_config() (
	set -e
	local_config="$tmp_dir/ssh-local"
	config="$tmp_dir/ssh-config"
	# OpenSSH expands ~ using the account database, even with HOME overridden.
	# Redirect the Include to a fixture so no personal SSH config is read.
	printf '%s\n' 'Host private-alias' '    HostName example.invalid' '    User fixture' > "$local_config"
	sed "s|^Include .*|Include \"$local_config\"|" ssh/config > "$config"
	settings=$(ssh -T -o CanonicalizeHostname=no -G -F "$config" private-alias)
	grep -qx 'hostname example.invalid' <<< "$settings"
	grep -qx 'user fixture' <<< "$settings"
	grep -qx 'addkeystoagent 3600' <<< "$settings"
	grep -qx 'controlmaster auto' <<< "$settings"
	grep -qx 'controlpersist 600' <<< "$settings"
	grep -q 'controlpath .*/control-' <<< "$settings"
	grep -qx 'forwardagent no' <<< "$settings"
	grep -qx 'serveraliveinterval 60' <<< "$settings"
	grep -qx 'serveralivecountmax 3' <<< "$settings"
	printf '%s\n' 'Host *' '    ControlMaster no' '    ControlPath none' '    ControlPersist no' >> "$local_config"
	settings=$(ssh -T -o CanonicalizeHostname=no -G -F "$config" private-alias)
	grep -qx 'controlmaster false' <<< "$settings"
	grep -qx 'controlpersist no' <<< "$settings"
	! grep -q '^controlpath ' <<< "$settings"
)

check_nvim_load() {
	if ! command -v nvim >/dev/null 2>&1; then
		skip "Neovim config load (Neovim unavailable)"
	elif ! ensure_tmp_dir; then
		skip "Neovim config load (temporary isolation directory unavailable)"
	else
		run_quiet "Neovim core config load" env HOME="$tmp_dir/nvim-home" \
			XDG_CACHE_HOME="$tmp_dir/nvim-cache" XDG_CONFIG_HOME="$tmp_dir/nvim-config" \
			XDG_DATA_HOME="$tmp_dir/nvim-data" XDG_STATE_HOME="$tmp_dir/nvim-state" \
			nvim --clean --headless -u NONE --cmd "set runtimepath^=$ROOT/nvim" \
			-c "lua vim.g.mapleader = ' '; require('edlwang.editor')" -c 'quitall!'
	fi
}

check_wezterm_load() {
	if ! command -v wezterm >/dev/null 2>&1; then
		skip "WezTerm config load (WezTerm unavailable)"
		return
	fi
	if ! wezterm --version >/dev/null 2>&1; then
		skip "WezTerm config load (WezTerm executable cannot run)"
		return
	fi
	if ! ensure_tmp_dir; then
		skip "WezTerm config load (temporary isolation directory unavailable)"
		return
	fi
	mkdir -p "$tmp_dir/wezterm-home" "$tmp_dir/wezterm-cache" \
		"$tmp_dir/wezterm-config" "$tmp_dir/wezterm-data"
	run_quiet "WezTerm config load" env HOME="$tmp_dir/wezterm-home" \
		XDG_CACHE_HOME="$tmp_dir/wezterm-cache" XDG_CONFIG_HOME="$tmp_dir/wezterm-config" \
		XDG_DATA_HOME="$tmp_dir/wezterm-data" wezterm --config-file "$ROOT/wezterm/wezterm.lua" show-keys
}

if ! command -v git >/dev/null 2>&1; then
	fail "Git is required to enumerate tracked files"
else
	check_shell
	check_lua
	check_json
	check_toml
	check_waybar
	check_sway
	check_provisioning
	run_quiet "Git whitespace errors" git diff --check
	check_prompt_parity
	check_whitelists
	check_nvim_load
	check_wezterm_load
fi

printf '\nSummary: %d passed, %d failed, %d skipped\n' "$passes" "$failures" "$skips"
((failures == 0))
