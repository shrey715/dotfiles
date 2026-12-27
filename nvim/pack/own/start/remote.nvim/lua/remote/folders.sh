# Runs on the other computer: the folders Neovim is still open in, and those in the home folder.
short() { case $1 in "$HOME") echo "~" ;; "$HOME"/*) echo "~${1#"$HOME"}" ;; *) echo "$1" ;; esac; }
dir=/tmp/nvim-remote-$(id -u)
nvim=$HOME/.local/share/nvim-remote/app/bin/nvim
if [ -O "$dir" ]; then
    for sock in $(ls -t "$dir"/*.sock 2> /dev/null); do
        if timeout 3 "$nvim" --server "$sock" --remote-expr 1 > /dev/null 2>&1; then
            echo "open $(short "$(cat "${sock%.sock}.folder" 2> /dev/null)")"
        else rm -f "$sock" "${sock%.sock}.folder"; fi
    done
fi
# Not for long: some home folders are huge, or on a slow network.
cd "$HOME" && timeout 6 find . -maxdepth 4 -mindepth 1 \( -name '.*' -o -name node_modules -o -name __pycache__ -o -name venv -o -name site-packages -o -name target \) -prune -o -type d -print 2> /dev/null | head -4000 | sed 's|^\.|dir ~|' | awk '{ print gsub("/", "/"), $0 }' | sort -k1,1n -k3 | cut -d' ' -f2-
true
