# Settings
export EDITOR="nvim --clean"
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export LANGUAGE=en_US
export BASH_SILENCE_DEPRECATION_WARNING=1
export HOMEBREW_NO_AUTO_UPDATE=
export HOMEBREW_USE_INTERNAL_API=
export TLDR_AUTO_UPDATE_DISABLED=

# Path definitions
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"

# Android Studio
export PATH="$PATH:$HOME/Library/Android/sdk/tools"
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
export PATH="$PATH:$HOME/Library/Android/sdk/emulator"
export ANDROID_EMULATOR_WAIT_TIME_BEFORE_KILL=5

export BAT_THEME="Solarized (dark)"
# bat can be used as a colorizing pager for man
export MANPAGER="sh -c 'col -bx | bat -l man -p'"

# Load secure environment variables from .localrc
[[ -f ~/.localrc ]] && source ~/.localrc

export JOBRAKE_CACHE_TTL="$((3600 * 24 * 90))" # 90 days in seconds

# LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
export CLAUDE_CODE_SUBAGENT_MODEL=opus
