#!/usr/bin/env sh

### -----------------------------------------------------------------###
# Homebrew packages and some other packages installation script
#
# aliases
alias bic="brew install --cask --yes"
alias bi="brew install --yes"
### -----------------------------------------------------------------###

# Critical ----
## Apps
# I trust these packages
bic 1password
bic alfred
bic tuna # Launch at speed of light
bic helium-browser # Chromium-based, see ya later Arc
bic zen-browser # Firefox-based
bic karabiner-elements
bic ghostty

## Cli tools
bi tldr # see simple help pages for packages
bi git # Not to interfere with the pre-installed version
bi git-lfs # Git Large File Storage
bi gh # GitHub CLI
bi gitleaks # secret scanner behind the pre-commit hook in ~/.gitconfig
bi act # run github actions locally
bi starship # Prompt for shell
bi tmux herdr # terminal multiplexers
bi stow # GNU Stow for symlink management
bi bat # better cat
bi ripgrep # better grep
bi fzf # fuzzy finder
bi fd # better find
bi tree # tree-like directory listing
bi jq
bi delta # better git diff
bi eza # better ls
bi lazygit # git TUI
bi 1password-cli
bi mas # Mac App Store CLI

# Productivity/Utilities ----
bic istat-menus # System monitoring
bic bartender # Hide menu bar items
bic cleanmymac # System cleaning and optimization
bic pastebot # Clipboard manager with the filters in pastebot/
bic cleanshot shottr # Screenshot/recording tools
bic alt-tab # cmd + tab alternative
bic keycastr # Keystroke visualizer

# Development ----
bic zed{,@preview}
bic visual-studio-code{,@insiders}
bic rstudio positron # R & Python IDE by Posit
bi neovim
bic docker # Container management
bi doxx xleak # docx, xlsx parsers

# Programming ----
bi python # pip is part of it
bic r # the cask version is recommended
bi lua # nvim installs it

## Pkg managers, kernels
bi uv
brew tap r-lib/rig && bic rig # install multiple R versions
bi ark arf # r kernel, console

### Linters, formatters, type checkers
uv tool install ruff # python linter/formatter
uv tool install ty # type checker
uv tool install prek # git hook runner, also behind the pre-commit hook in ~/.gitconfig
# Air r formatter
curl -LsSf https://github.com/posit-dev/air/releases/latest/download/air-installer.sh | sh

# Literate programming ----
bi pandoc # universal document converter
bi quarto
bi typst # better latex
bi glow # Markdown viewer

## Databases ----
bi duckdb
bi postgresql
bic beekeeper-studio # Database GUI
bi harlequin # SQL client for the terminal

## GIS ----
# GIS libraries
bi proj gdal geos udunits
bic qgis

## Web and API ----
# API tools
bic yaak bruno insomnia

# API Hacking
bic mitmproxy
bic burp-suite

# For android virtual devices
bic android-studio # installs emulator adb fastboot
bi apktool jadx # Decompile android apps

# Security & Privacy ----
bic tailscale
bic adguard{,-vpn} # Adblocker + VPN
bic {little,micro}-snitch # Network & device monitor
bic rustdesk # Remote desktop

# Cloud storage ----
bic google-drive
bic macfuse # for pcloud-drive for mounting the cloud storage as a virtual drive
bic cryptomator # Encrypt files and folders

# Misc ----
bic pdf-expert # PDF reader
bic zotero # Reference manager
bic raindropio # Bookmark manager
bic the-unarchiver # faster than archive utility for unzipping
bic hazel # Automated file organization
bic netnewswire # RSS reader
bic anki # Flashcards
bic microsoft-outlook

# Media, Social, Communication ----
bic spotify
bi ffmpeg imagemagick
# brew tap iina/homebrew-mpv-iina && bi mpv-iina || bi --HEAD iina/mpv-iina/mpv-iina
# install rather from the releases page
bic whatsapp signal telegram discord
bic zoom microsoft-teams

# AI tools ----
bic ollama lm-studio  # Local LLMs
bic claude # Anthropic
bic chatgpt # OpenAI
bi claude-code codex pi # Agentic coding
bic voiceink # stt

# cleanup
unalias bi
unalias bic
unalias bic_trusted
