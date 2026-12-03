# Login shells read ~/.bash_profile instead of ~/.bashrc; source ~/.bashrc here
# so login and non-login shells load the same interactive config.
if [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
