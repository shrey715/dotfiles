# Runs on the other computer: finds the Neovim that is still open in a folder, or starts one, and says where it listens.
umask 077
cd "$HOME" || exit 1
case $1 in "~"*) cd "$HOME/${1#\~}" || exit 1 ;; *) cd "$1" || exit 1 ;; esac
dir=/tmp/nvim-remote-$(id -u)
mkdir -p "$dir"
if [ ! -O "$dir" ] || [ -L "$dir" ]; then echo "$dir belongs to someone else" >&2; exit 1; fi
nvim=$HOME/.local/share/nvim-remote/app/bin/nvim
export NVIM_APPNAME=nvim-remote NVIM_REMOTE=1 COLORTERM=truecolor
answers() { timeout 3 "$nvim" --server "$1" --remote-expr 1 > /dev/null 2>&1; }
sock=$dir/$(pwd -P | cksum | cut -d' ' -f1).sock
pwd -P > "${sock%.sock}.folder"
if ! answers "$sock"; then
    rm -f "$sock"
    # A login shell, so it finds the same programs as you do there.
    setsid "${SHELL:-/bin/sh}" -lc "exec '$nvim' --headless --listen '$sock'" > /dev/null 2>&1 < /dev/null &
    i=0
    while [ ! -S "$sock" ] && [ $i -lt 60 ]; do sleep 0.1; i=$((i + 1)); done
fi
[ -S "$sock" ] && touch "$sock" && echo "$sock"
