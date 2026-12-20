# Exit the shell, vim-style.
alias :q='exit'
# Exit the shell.
alias q='exit'

# Go up one directory.
alias ..='cd ../'
# Go up two directories.
alias ...='..; ..;'
# Go up three directories.
alias ....='..; ..; ..;'
# Go up four directories.
alias .....='..; ..; ..; ..;'
# Go to the home directory.
alias ~='cd ~'

# Let aliases work after sudo: the trailing space makes zsh expand the
# next word as an alias too.
alias sudo='sudo '
# Add SSH keys to the agent, storing their passphrases in the macOS keychain.
alias addcreds='ssh-add -K'

# Clear the screen.
alias c='clear'
# Delete recursively, without asking.
alias rmrf='rm -rf'
# Clear the screen, then list the current directory.
alias cls='c; ls'

# Go to ~/src.
alias src='j src'
# Go to the dotfiles repo.
alias dots='j dots'
# Go to the dotfiles repo and open Neovim there.
alias dotsv='dots; v'
# alias dotsv='dots; renameTab "dots"; v'

# Go to the notes repo.
alias notes='j notes'
# Go to the notes repo and open Neovim there.
alias notesv='notes; v'
# alias notesv='notes; renameTab "notes"; v'
# alias work='j plat; renameTab "work";'

# Go to the platform repo.
alias work='j plat'
# Go to the platform repo and open Neovim there.
alias workv='work; v'

# Open the notes repo in Neovim, in a new Ghostty window.
gnotesv() { open -na Ghostty --args -e "zsh -ic notesv"; }
# Open the platform repo in Neovim, in a new Ghostty window.
gworkv() { open -na Ghostty --args -e "zsh -ic workv"; }
# Open the dotfiles repo in Neovim, in a new Ghostty window.
gdotsv() { open -na Ghostty --args -e "zsh -ic dotsv"; }

# Go to ~/Documents/test data.
alias tdata='j tdata'
# Go to ~/.config.
alias xconf='j xconf'
# Go to the Neovim config, ~/.config/nvim.
alias xconvim='j xconf-nvim'
# Go to ~/.local/state.
alias xstate='j xstate'
# Go to ~/Documents.
alias docs='j docs'
# Go to the screenshots folder, ~/Pictures/screenshots.
alias shots='j shots'
# Go to ~/Downloads.
alias dls='j dls'
# Go to ~/Downloads/slack.
alias dlslack='j dlslack'

# Open .zshrc from the dotfiles repo in Neovim.
alias zshrc="v $HOME/src/dotfiles/zsh/.zshrc"
# Open the dotfiles repo's zsh folder in Neovim.
alias allZsh="v $HOME/src/dotfiles/zsh"
# alias alarc="v $HOME/src/dotfiles/alacritty/.config/alacritty/alacritty.toml"

# Open the WezTerm config from the dotfiles repo in Neovim.
alias wezrc="v $HOME/src/dotfiles/wezterm/.wezterm.lua"
# Open the dotfiles repo's WezTerm folder in Neovim.
alias allWez="v $HOME/src/dotfiles/wezterm"

# Restart zsh in place, reloading the config.
alias rezsh='exec zsh'

# Show the weather forecast for $MY_LOCATION from wttr.in, in US units.
function wttr() {
  curl "wttr.in/$MY_LOCATION?u"
}
# Show the current weather and today's forecast for $MY_LOCATION.
function wttr1() {
  curl "wttr.in/$MY_LOCATION?1"
}
# Show the weather for $MY_LOCATION from wttr.in's `3` view, in US units.
function wttr3() {
  curl "wttr.in/$MY_LOCATION?3&u"
}
# Save the weather for $MY_LOCATION as an image, ~/Downloads/wttr.png,
# and open it.
function wttrpng() {
  curl "wttr.in/$MY_LOCATION.png?u" >"$HOME/Downloads/wttr.png" && open "$HOME/Downloads/wttr.png"
}

# Print text in alternating mOcKiNg case, via fuckitup.
#
# $@: Text to convert
function fup() {
  result=$(fuckitup -f "$@")
  echo "$result"
}
# Convert text to alternating mOcKiNg case and copy it to the clipboard.
#
# $@: Text to convert
function fupc() {
  if [ "$MY_SYSTEM" = "linux" ]; then
    fup "$@" | copy
  elif [ "$MY_SYSTEM" = "mac" ]; then
    fup "$@" | pbcopy
  fi
}

# Open regex101.com in the browser.
alias oreg='o https://regex101.com'

# Run httpie. Pinned to its full path because the http-server npm package
# also installs an `http` command.
alias http='/opt/homebrew/bin/http'
# Run the http-server npm package from its npx cache.
alias http-server='$HOME/.npm/_npx/e5196fa6dc3cecbc/node_modules/.bin/http-server'

# Stow dotfiles packages into $HOME without folding directories, skipping
# compiled .zwc files. Takes package names; run it from the dotfiles repo.
alias unstow='stow --no-folding --target=$HOME --ignore="\.zwc$"'
# Stow every dotfiles package, plus the ones for this OS.
function unstowAll() {
  cd "$HOME/src/dotfiles/"

  unstow alacritty
  unstow ctags
  unstow espanso
  unstow git
  unstow neovim
  unstow notes
  unstow personal-scripts
  unstow rss
  unstow wezterm
  unstow zsh

  if [[ "$MY_SYSTEM" == "mac" ]]; then
    unstow macos
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    unstow i3wm
  elif [[ "$MY_SYSTEM" == "windows" ]]; then
    unstow windows
  fi
}

# alias lcli="linear-client"

# alias scon="/Applications/SelfControl.app/Contents/MacOS/selfcontrol-cli --uid $(id -u $(whoami))"
# alias scon="/Applications/SelfControl.app/Contents/MacOS/org.eyebeam.SelfControl $(id -u $(whoami)) --install"
# function selfControlBlock() {
#   if [[ -z "$1" ]]; then
#     block="socialMedia"
#   else
#     block=$1
#   fi
#
#   if [[ -z "$2" ]]; then
#     t="26"
#   else
#     t=$2
#   fi
#
#   d="$(date -v+"$t"M -u "+%Y-%m-%d %H:%M:%S")"
#   l="$SELFCONTROL_BLOCKLISTS$block.selfcontrol"
#   # scon start --blocklist "$l" --enddate "$d"
#   scon "$l" "$d"
# }
# alias scos="selfControlBlock"

# alias noSlack='node ~/site-block.js email'
# alias noFood='node ~/site-block.js seamless'
# alias noChat='node ~/site-block.js socialMedia'

# alias lux="luxafor"

# alias bright='brightnessctl s '

# alias alacreate='alacritty msg create-window '

# Set a property in a JSON file, in place, with jq.
#
# $1: File
# $2: jq path, e.g. .server.port
# $3: Value (written as a string)
function update_json_property() {
  local file="$1"
  local json_path="$2"
  local value="$3"

  if [[ ! -f "$file" ]]; then
    echo "Error: File not found: $file"
    return 1
  fi

  local tmp_file="$file.tmp"
  jq "$json_path = \"$value\"" "$file" >"$tmp_file"
  mv "$tmp_file" "$file"
}

# Set a property in a YAML file, in place, with yq.
#
# $1: File
# $2: yq path, e.g. .server.port
# $3: Value (written as a string)
function update_yaml_property() {
  local file="$1"
  local yaml_path="$2"
  local value="$3"

  if [[ ! -f "$file" ]]; then
    echo "Error: File not found: $file"
    return 1
  fi

  local tmp_file="$file.tmp"
  yq eval "$yaml_path = \"$value\"" "$file" >"$tmp_file"
  mv "$tmp_file" "$file"
}

# Jump to a zshmarks bookmark. Takes the bookmark name.
alias j='jump'
# Bookmark the current folder. Takes a name.
alias b='bookmark'
# List zshmarks bookmarks.
alias shm='showmarks'

# Run a command, then cd back to where you were.
#
# $1: Command, as one string
function runThenReturn() {
  pwd=$(pwd)
  eval "$1"
  cd "$pwd"
}

# Uppercase stdin.
function toUpper() {
  tr '[:lower:]' '[:upper:]'
}

# Print the 1-based position of a value in a list, or -1.
#
# $1: Value
# $@: List, after the first
function find_index() {
  local input="$1"
  shift
  local options=("$@")

  for i in $(seq 1 ${#options[@]}); do
    if [[ "${options[$i]}" == "$input" ]]; then
      echo "$i"
      return 0
    fi
  done

  echo "-1"
  return 1
}

# Show a desktop notification (osascript on macOS, notify-send on Linux).
#
# $1: Message
# $2: [Optional] Title
function createNotification() {
  if [[ "$MY_SYSTEM" == "mac" ]]; then
    if [[ -z "$2" ]]; then
      osascript -e "display notification \"$1\""
    else
      osascript -e "display notification \"$1\" with title \"$2\""
    fi
  elif [[ "$MY_SYSTEM" == "linux" ]]; then
    if [[ -z "$2" ]]; then
      notify-send "$1"
    else
      notify-send "$2" "$1"
    fi
  fi
}
