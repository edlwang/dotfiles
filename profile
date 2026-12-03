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
