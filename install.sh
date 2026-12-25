#!/bin/zsh -f
set -eu
cd "${0:A:h}"
HOME=${HOME:A}
[[ -d $HOME && $HOME != / ]] || exit 1
if (( $# > 1 )) || [[ $# == 1 && $1 != --all ]]; then
  echo 'Usage: ./install.sh [--all]' >&2
  exit 2
fi

typeset -A links=(
  zsh/zprofile              .zprofile
  zsh/zshrc                 .zshrc
  git/ignore                .gitignore_global
  git/config                .config/git/dotfiles
  nvim                      .config/nvim
  aerospace.toml            .aerospace.toml
  Cursor/keybindings.json   'Library/Application Support/Cursor/User/keybindings.json'
  Code/keybindings.json     'Library/Application Support/Code/User/keybindings.json'
)

# Check the entire list before moving any originals.
for src dest in "${(@kv)links}"; do
  target="$HOME/$dest"
  [[ -e files/$src ]] || { echo "Missing: files/$src" >&2; exit 1; }
  if [[ ${target:h:A} != ${target:h} || ( -L $target && $(readlink "$target") != "$PWD/files/$src" ) ]]; then
    echo "Conflicting link: $target" >&2
    exit 1
  fi
done

if [[ ${1:-} == --all ]]; then
  [[ $(sysctl -in sysctl.proc_translated) != 1 ]] || { echo 'Use a native terminal' >&2; exit 1; }
  prefix=/usr/local
  if [[ $(uname -m) == arm64 ]]; then prefix=/opt/homebrew; fi
  if [[ ! -x $prefix/bin/brew ]]; then
    installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
    /bin/bash -c "$installer"
  fi
  export PATH="$prefix/bin:$PATH"
  brew bundle install --no-upgrade --file=Brewfile
fi

backup=''
for src dest in "${(@kv)links}"; do
  target="$HOME/$dest"
  [[ -L $target ]] && continue
  mkdir -p "${target:h}"
  if [[ -e $target ]]; then
    if [[ -z $backup ]]; then
      mkdir -p -m 700 "$HOME/.dotfiles-backups"
      backup=$(mktemp -d "$HOME/.dotfiles-backups/links.XXXXXXXX")
      echo "Backup: $backup"
    fi
    mkdir -p "$backup/${dest:h}"
    mv "$target" "$backup/$dest"
  fi
  if ! ln -s "$PWD/files/$src" "$target"; then
    if [[ -n $backup && -e $backup/$dest && ! -e $target && ! -L $target ]]; then
      mv "$backup/$dest" "$target"
    fi
    exit 1
  fi
  echo "$dest -> files/$src"
done

if [[ ! -e ~/.gitconfig && ! -L ~/.gitconfig ]]; then
  git config --file ~/.gitconfig include.path '~/.config/git/dotfiles'
elif ! git config --file ~/.gitconfig --get-all include.path | grep -Fxq '~/.config/git/dotfiles'; then
  echo 'Review ~/.gitconfig and include ~/.config/git/dotfiles manually.'
fi
[[ ${1:-} == --all ]] || exit 0

export NVM_DIR="$HOME/.nvm"
if [[ ! -e $NVM_DIR ]]; then
  git clone --depth 1 --branch v0.40.3 https://github.com/nvm-sh/nvm.git "$NVM_DIR"
fi
(
  unsetopt nounset
  source "$NVM_DIR/nvm.sh" --no-use
  nvm install 22
  if [[ ! -e $NVM_DIR/alias/default ]]; then nvm alias default 22; fi
)
nvim --headless '+Lazy! restore' +qa </dev/null

extensions=(asvetliakov.vscode-neovim dbaeumer.vscode-eslint eamodio.gitlens
  editorconfig.editorconfig esbenp.prettier-vscode mhutchie.git-graph
  ms-ceintl.vscode-language-pack-ru pkief.material-icon-theme
  streetsidesoftware.code-spell-checker tal7aouy.theme redhat.vscode-yaml
  anthropic.claude-code openai.chatgpt)
failed=()
for editor binary in Cursor 'Cursor.app/Contents/Resources/app/bin/cursor' Code 'Visual Studio Code.app/Contents/Resources/app/bin/code'; do
  settings="$HOME/Library/Application Support/$editor/User/settings.json"
  if [[ ! -e $settings && ! -L $settings ]]; then
    sed "s|@BREW@|$prefix|g" "files/$editor/settings.json.in" > "$settings"
  fi
  cli="/Applications/$binary"
  [[ -x $cli ]] || { echo "Skipped: $editor"; continue; }
  installed=$("$cli" --list-extensions)
  for extension in $extensions; do
    grep -Fxiq "$extension" <<< "$installed" || "$cli" --install-extension "$extension" || failed+=("$editor/$extension")
  done
done
if (( ${#failed} )); then echo "Failed: $failed" >&2; exit 1; fi
