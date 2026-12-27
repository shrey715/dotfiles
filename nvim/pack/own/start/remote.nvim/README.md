# remote.nvim

Work on another computer over SSH from inside Neovim, the way VS Code's Remote - SSH does.

Neovim runs on the other computer, next to your files, language servers and terminal. Your window connects to it with
`:connect`, which Neovim has had since 0.12, so what you see is the other one. It goes on running when you leave or the
connection breaks, with everything you had open.

- `:Remote` lists the computers in `~/.ssh/config` and where you were last. Then it asks for the folder to work in:
  what is still open there, recent ones, or any other in your home folder
- `:Remote computer:folder` goes straight there
- `:Remote`, over there, brings your window back and leaves everything open. `:qa` closes it, and brings you back as well
- `:Remote! computer` removes everything this has put there
- `:h remote.nvim`

ssh asks for passwords, codes and new keys itself, in a small window. One connection carries everything, so it asks once.

## What it needs

Here: Neovim 0.12, `ssh`, `curl`, `tar` and `sha256sum`. There: Linux with glibc, and a server that passes connections
on, which OpenSSH does unless `AllowStreamLocalForwarding` is off. No root, and no internet over there.

## What it does over there

It copies the official Neovim, after checking its sum, and your setup with its plugins. The plugins are only copied again
when their versions change. All of it is in folders called `nvim-remote` in `~/.config`, `~/.local` and `~/.cache`, so a
Neovim that is there already isn't touched. Copying text reaches your clipboard through the terminal (OSC 52).

`NVIM_REMOTE` is set over there, and `vim.g.remote_host` has the name, for your statusline.
