# Login environment shared by shells and the graphical session.
if [ -r "$HOME/.local/bin/env" ]; then
    . "$HOME/.local/bin/env"
fi
if [ -r "$HOME/.cargo/env" ]; then
    . "$HOME/.cargo/env"
fi

if [ -r "$HOME/.shellenv" ]; then
    . "$HOME/.shellenv"
    path_prepend "$HOME/.pixi/bin"
    path_prepend "$HOME/.local/bin"
fi

# Keep a forwarded agent or a socket supplied by the session.
if [ -z "${SSH_AUTH_SOCK:-}" ] && [ -n "${XDG_RUNTIME_DIR:-}" ]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
fi
