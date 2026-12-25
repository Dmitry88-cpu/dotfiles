#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
export HOME=${sandbox:A}
unset GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE
fail() { echo "FAIL: $*" >&2; exit 1; }

# Invalid arguments and foreign links must stop before any writes.
echo original > ~/.zshrc
if ./install.sh status link; then fail arguments; fi
[[ ! -d ~/.dotfiles-backups && ! -L ~/.zshrc ]] || fail writes
ln -s missing ~/.zprofile
if ./install.sh; then fail conflict; fi
[[ ! -d ~/.dotfiles-backups && ! -e ~/.config && $(readlink ~/.zprofile) == missing ]] || fail preflight
unlink ~/.zprofile

mkdir -p ~/.config/nvim
echo local > ~/.config/nvim/init.lua
./install.sh
[[ $(readlink ~/.zshrc) == "$PWD/files/zsh/zshrc" ]] || fail zsh
[[ $(readlink ~/.config/nvim) == "$PWD/files/nvim" ]] || fail nvim
[[ -L "$HOME/Library/Application Support/Code/User/keybindings.json" ]] || fail spaces
[[ $(git config --global --includes --get core.editor) == nvim ]] || fail include
[[ $(cat ~/.dotfiles-backups/*/.zshrc) == original ]] || fail backup
[[ $(cat ~/.dotfiles-backups/*/.config/nvim/init.lua) == local ]] || fail directory

git config --global user.name 'Local User'
./install.sh
[[ $(git config --global user.name) == 'Local User' ]] || fail identity
copies=(~/.dotfiles-backups/*)
(( ${#copies} == 1 )) || fail repeat
echo OK
