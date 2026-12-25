#!/bin/zsh -f
set -eu

defaults write com.apple.dock orientation -string left
defaults write com.apple.dock tilesize -float 39
defaults write com.apple.dock magnification -bool true
defaults write com.apple.dock autohide -bool false
defaults write com.apple.finder FXPreferredViewStyle -string glyv
defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool true
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool true
