# Источник в files/ → путь от домашнего каталога. Оба Mac.
link zsh/zprofile .zprofile
link zsh/zshrc .zshrc
link git/ignore .gitignore_global
link git/config .config/git/dotfiles
link nvim .config/nvim
link aerospace.toml .aerospace.toml
link finicky.js .finicky.js
link Cursor/keybindings.json 'Library/Application Support/Cursor/User/keybindings.json'
link Code/keybindings.json 'Library/Application Support/Code/User/keybindings.json'

# Только при полной установке. Существующие settings.json сохраняются.
profile iterm2/dotfiles.json 'Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json'
# Cursor устанавливается отдельно, пока токен Homebrew указывает на другое приложение.
editor Cursor 'Cursor.app/Contents/Resources/app/bin/cursor'
editor Code 'Visual Studio Code.app/Contents/Resources/app/bin/code'

# Homebrew сам выбирает архитектуру. Установка без удаления других пакетов.
formulae=(git git-lfs gh neovim fd fzf ripgrep lazygit tmux mkcert blueutil postgresql@17)
apps=(iterm2 font-jetbrains-mono-nerd-font font-fira-code-nerd-font
      nikitabobko/tap/aerospace finicky google-chrome visual-studio-code
      docker-desktop dbeaver-community postman obsidian telegram monitorcontrol
      iina codex-app claude-code)
# Сохраняем приложения, установленные с сайта или из App Store.
typeset -A bundles=(
  iterm2 iTerm aerospace AeroSpace finicky Finicky google-chrome 'Google Chrome'
  visual-studio-code 'Visual Studio Code' docker-desktop Docker dbeaver-community DBeaver
  postman Postman obsidian Obsidian telegram Telegram monitorcontrol MonitorControl
  iina IINA codex-app Codex
)
node_major=22
extensions=(asvetliakov.vscode-neovim dbaeumer.vscode-eslint eamodio.gitlens
  editorconfig.editorconfig esbenp.prettier-vscode mhutchie.git-graph
  ms-ceintl.vscode-language-pack-ru pkief.material-icon-theme
  streetsidesoftware.code-spell-checker tal7aouy.theme redhat.vscode-yaml
  anthropic.claude-code openai.chatgpt)
# Изменения вступают в силу после повторного входа.
pref com.apple.dock orientation string left
pref com.apple.dock tilesize float 39
pref com.apple.dock magnification bool true
pref com.apple.dock autohide bool false
pref com.apple.finder FXPreferredViewStyle string glyv
pref com.apple.finder ShowHardDrivesOnDesktop bool true
pref com.apple.finder ShowExternalHardDrivesOnDesktop bool true
pref com.apple.AppleMultitouchTrackpad Clicking bool true
pref com.apple.AppleMultitouchTrackpad TrackpadRightClick bool true
pref NSGlobalDomain com.apple.swipescrolldirection bool true
