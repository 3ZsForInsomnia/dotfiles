#!/usr/bin/env zsh
# Global Aliases (-g) for ZSH
# These aliases can be used anywhere in a command line, not just at the beginning

# ===== SEARCHING =====

# Search the piped output with ripgrep, ignoring case. Takes the pattern.
alias -g G='| rg -i '
# Keep the piped lines that don't match. Takes the pattern.
alias -g GV='| rg -v'
# Search the piped output, with 3 lines of context around each match.
# Takes the pattern.
alias -g GC='| rg -C 3'

# ===== SELECTION =====

# Filter the piped output interactively in fzf.
alias -g F='| fzf'

# ===== TEXT PROCESSING =====

# Page the piped output in less.
alias -g L='| less'
# Sort the piped output.
alias -g SO='| sort'
# Sort the piped output and drop duplicate lines.
alias -g U='| sort | uniq'
# Count how many times each piped line occurs.
alias -g UC='| sort | uniq -c'
# Count how many times each piped line occurs, most frequent first.
alias -g USD='| sort | uniq -c | sort -nr'

# ===== TRUNCATION =====

# First 10 lines of the piped output.
alias -g H='| head'
# First 10 lines of the piped output.
alias -g H1='| head -n 10'
# First 20 lines of the piped output.
alias -g H2='| head -n 20'
# Last 10 lines of the piped output.
alias -g T='| tail'
# Last 10 lines of the piped output.
alias -g T1='| tail -n 10'
# Last 20 lines of the piped output.
alias -g T2='| tail -n 20'

# ===== DATA FORMATTING =====

# Process the piped JSON with jq. Takes a jq filter.
alias -g J='| jq'
# Explore the piped JSON interactively in fx.
alias -g Z='| fx'

# ===== TEXT MANIPULATION =====

# Run a command on the piped lines with xargs. Takes the command.
alias -g X='| xargs'
# Cut columns out of the piped lines. Takes cut's options, e.g. -d and -f.
alias -g C='| cut'
# Translate or delete characters in the piped output. Takes tr's sets.
alias -g TR='| tr'
# Edit the piped output with sed. Takes the sed script.
alias -g S='| sed'
# Process the piped output with awk. Takes the awk program.
alias -g A='| awk'
# Count the piped lines.
alias -g W='| wc -l'

# ===== COLUMN EXTRACTION =====

# Print one whitespace-separated column of the piped output.
# Takes the column number.
alias -g K='| awky'

# Print one whitespace-separated column of each input line.
#
# $1: Column number
function awky() {
  awk -v var="$1" '{print $var}'
}

# Column selection shortcuts
for i in {1..9}; do
  alias -g F$i="| awky $i"
done

# ===== CLIPBOARD OPERATIONS =====

if [ "$MY_SYSTEM" = "linux" ]; then
  clipboard_copy='xclip -sel clip'
  clipboard_paste='xclip -sel clip -o'
  clipboard_manager='copyq'
elif [ "$MY_SYSTEM" = "mac" ]; then
  clipboard_copy='pbcopy'
  clipboard_paste='pbpaste'
  clipboard_manager='/Applications/CopyQ.app/Contents/MacOS/CopyQ'
fi

# Copy the piped output to the clipboard.
alias -g PC="| $clipboard_copy"
# Print the clipboard.
alias -g PP="| $clipboard_paste"
# Copy stdin to the clipboard.
alias P="$clipboard_copy"
# Copy stdin to the clipboard.
alias copy="$clipboard_copy"
# Print the clipboard.
alias paste="$clipboard_paste"
# CopyQ's command-line client, for the clipboard history.
alias clip="$clipboard_manager"

unset clipboard_copy clipboard_paste clipboard_manager

# Print an entry from CopyQ's clipboard history.
#
# $1: [Optional] Position in the history, default 0 (the latest)
function cl() {
  local position=${1:-0}
  clip read "$position"
}

# Print an entry from CopyQ's clipboard history, for use in command
# substitution, e.g. $(CL 1).
#
# $1: [Optional] Position in the history, default 0 (the latest)
function CL() {
  local position=${1:-0}
  cl "$position" # No need for echo + command substitution
}

# ===== EDITING & OUTPUT =====

# Open the piped output in Neovim.
alias -g V='| nvim '
# Write the output to wtf.txt in the current directory.
alias -g O='> wtf.txt'
