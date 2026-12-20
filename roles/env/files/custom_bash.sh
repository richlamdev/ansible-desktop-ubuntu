# ~/.bashrc.d/custom_bash.sh

# ---------------------------------------------------------------------------
# History
# ---------------------------------------------------------------------------
HISTSIZE=100000
HISTFILESIZE=100000
HISTFILE="$HOME/.bash_history"
HISTCONTROL=ignoreboth:erasedups
HISTIGNORE="&:[ ]*:exit:ls:bg:fg:history:clear:pwd:cd *:export AWS_*"

# ---------------------------------------------------------------------------
# Aliases
# ---------------------------------------------------------------------------
alias pbcopy='_clipboard_copy'
alias pbpaste='_clipboard_paste'
alias dateu='echo -e "\n\e[32m$(date)\e[0m\n\e[33m$(date -u)\e[0m\n"'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias myip='dig +short myip.opendns.com @resolver1.opendns.com'
alias ipa='ip -4 a | awk '\''BEGIN {print ""} /^[0-9]+:/ {iface=$2; sub(":", "", iface); print "\033[1;33m" iface "\033[0m"} /inet / {split($2, ip, "/"); printf "  \033[1;36m%-15s\033[0m\n", ip[1]} END {print ""}'\'
alias update='sudo apt update && sudo apt dist-upgrade -y && sudo snap refresh && sudo apt autoremove -y && sudo apt clean'
alias check-apt-update='sudo apt update && apt list --upgradeable'
alias check-unattended='sudo apt update && sudo unattended-upgrade --dry-run'
alias check-snap='sudo snap refresh --list'
alias g='git'
alias tf='terraform'
alias bedit='(cd ~/.bashrc.d && ${EDITOR:-vim} custom_bash.sh)'
alias bload='source ~/.bashrc'
alias open='xdg-open'
alias lsblk='lsblk -e 7 -o NAME,SIZE,MOUNTPOINT,TYPE,FSTYPE'
alias ti="timg -pk -U"

# ---------------------------------------------------------------------------
# Shell options
# ---------------------------------------------------------------------------
shopt -s autocd
shopt -s cdspell
shopt -s direxpand
shopt -s dirspell

# ---------------------------------------------------------------------------
# Clipboard helpers (Wayland / X11)
# ---------------------------------------------------------------------------
_clipboard_copy() {
  if [ -n "$WAYLAND_DISPLAY" ]; then
    wl-copy
  elif [ -n "$DISPLAY" ]; then
    xclip -sel clip
  else
    echo "pbcopy: no display server detected" >&2
    return 1
  fi
}

_clipboard_paste() {
  if [ -n "$WAYLAND_DISPLAY" ]; then
    wl-paste --no-newline
  elif [ -n "$DISPLAY" ]; then
    xclip -sel clip -o
  else
    echo "pbpaste: no display server detected" >&2
    return 1
  fi
}

# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

# render most recent image or pdf in the folder
til() {
  local n="${1:-1}"
  [[ $n =~ ^[1-9][0-9]*$ ]] || {
    echo "usage: til [N]" >&2
    return 1
  }

  local file
  file=$(
    find . -maxdepth 1 -type f -printf '%T@ %p\0' |
      sort -z -rn |
      sed -z -n "${n}p" |
      cut -z -d' ' -f2- |
      tr -d '\0'
  )

  [[ -n $file ]] && ti "$file" || {
    echo "til: no file #$n" >&2
    return 1
  }
}

# render images or pdfs in tile layout
ils() {
  local w=$((${COLUMNS:-120} - 4))
  if [[ $# -eq 0 ]]; then
    local f files=()
    for f in *.png *.jpg *.jpeg *.webp *.gif *.pdf; do
      [[ -f $f ]] && files+=("$f")
    done
    [[ ${#files[@]} -eq 0 ]] && {
      echo "ils: no images or PDFs in current directory" >&2
      return 1
    }
    set -- "${files[@]}"
  fi
  command timg -pk -U -g "${w}x" --grid=2 -C --title="%b" --frames=1 "$@"
}

# google search from the command line (URL-encodes the query)
google() {
  local query
  query=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote_plus(" ".join(sys.argv[1:])))' "$@")
  xdg-open "https://www.google.com/search?q=${query}" >/dev/null 2>&1 &
}

# pretty-print CSV files
pretty_csv() {
  perl -pe 's/((?<=,)|(?<=^)),/ ,/g;' "$@" | column -t -s, | batcat -S
}

mkcd() {
  mkdir -p -- "$1" && cd -P -- "$1" && pwd
}

# ---------------------------------------------------------------------------
# AWS sandbox credentials
# ---------------------------------------------------------------------------
acg() {
  . ~/.local/bin/$USER/sandbox-creds.sh
  sts
}

acg-clear() {
  . ~/.local/bin/$USER/sandbox-creds-delete.sh
  sts
}

# Show AWS-related env vars and the current identity.
# Only the access key ID is partially shown; secrets are reported as "(set)".
sts() {
  local var value
  local has_env_creds=false

  echo ""

  # Credential env vars override the profile, so flag them first
  for var in AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN; do
    value="${!var}"
    if [ -n "$value" ]; then
      has_env_creds=true
      if [ "$var" = AWS_ACCESS_KEY_ID ]; then
        echo -e "\e[31m⚠ $var: \e[90m${value:0:5}...\e[0m"
      else
        echo -e "\e[31m⚠ $var: \e[90m(set)\e[0m"
      fi
    fi
  done

  # Other AWS env vars (credentials and AWS_PROFILE are handled separately)
  for var in $(env | grep '^AWS_' | cut -d= -f1 | sort); do
    case "$var" in
      AWS_ACCESS_KEY_ID | AWS_SECRET_ACCESS_KEY | AWS_SESSION_TOKEN | AWS_SECURITY_TOKEN | AWS_PROFILE) continue ;;
    esac
    echo -e "\e[33m$var: \e[36m${!var}\e[0m"
  done

  # Show profile, and warn if env creds will override it
  if [ -n "$AWS_PROFILE" ]; then
    if [ "$has_env_creds" = true ]; then
      echo -e "\e[33mAWS_PROFILE: \e[90m$AWS_PROFILE \e[31m(overridden by env vars above)\e[0m"
    else
      echo -e "\e[33mAWS_PROFILE: \e[36m$AWS_PROFILE\e[0m"
    fi
  fi

  echo ""
  aws sts get-caller-identity
}

# ---------------------------------------------------------------------------
# Completions (each is skipped if the tool isn't installed)
# ---------------------------------------------------------------------------

# minikube autocomplete
#source <(minikube completion bash)

# kubectl autocomplete
if command -v kubectl >/dev/null 2>&1; then
  source <(kubectl completion bash)
  alias k='kubectl'
  complete -o default -F __start_kubectl k
fi

# aws autocomplete
[ -x /usr/local/bin/aws_completer ] && complete -C '/usr/local/bin/aws_completer' aws

# terraform autocomplete
[ -x /usr/bin/terraform ] && complete -C /usr/bin/terraform terraform

# vagrant command completion
if [ -d /opt/vagrant/embedded/gems/gems ]; then
  VAGRANT_COMPLETION=$(find /opt/vagrant/embedded/gems/gems/ -type f -path "*/vagrant-*/contrib/bash/completion.sh" 2>/dev/null | sort -V | tail -n 1)
  [ -f "$VAGRANT_COMPLETION" ] && . "$VAGRANT_COMPLETION"
fi

# pipx autocomplete
command -v register-python-argcomplete >/dev/null 2>&1 && eval "$(register-python-argcomplete pipx)"

# ---------------------------------------------------------------------------
# Tool integrations
# ---------------------------------------------------------------------------

# zoxide (smarter cd)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# go toolchain installed from https://go.dev/dl/ by the dev-tools role
export GOPATH="${GOPATH:-$HOME/go}"
case ":$PATH:" in
  *":$GOPATH/bin:"*) ;;
  *) export PATH="$PATH:$GOPATH/bin" ;;
esac

# ---------------------------------------------------------------------------
# Show all aliases and functions defined in ~/.bashrc and ~/.bashrc.d
# ---------------------------------------------------------------------------
bshow() {
  local files=("$HOME/.bashrc")

  if [ -d "$HOME/.bashrc.d" ]; then
    while IFS= read -r -d '' file; do
      files+=("$file")
    done < <(find "$HOME/.bashrc.d" -type f -name "*.sh" -print0 2>/dev/null)
  fi

  echo -e "\e[1;36m━━━ Aliases ━━━\e[0m"
  for file in "${files[@]}"; do
    grep -H -E '^\s*alias ' "$file" 2>/dev/null | sed "s|$HOME|~|"
  done | sed 's/^\([^:]*\):\s*alias /\1: /' | sort -t: -k2 | while IFS=: read -r filepath line; do
    name="${line%%=*}"
    rest="${line#*=}"
    filename=$(basename "$filepath")
    echo -e "\e[0;32m${name}\e[0m=${rest} \e[0;90m[${filename}]\e[0m"
  done

  echo -e "\n\e[1;33m━━━ Functions ━━━\e[0m"
  for file in "${files[@]}"; do
    grep -H -E '^(function [a-zA-Z_]|^[a-zA-Z_].*\(\)\s*\{)' "$file" 2>/dev/null | sed "s|$HOME|~|"
  done | sed 's/function //; s/().*//; s/^\([^:]*\):\s*/\1: /' | sort -t: -k2 | while IFS=: read -r filepath line; do
    filename=$(basename "$filepath")
    echo -e "\e[0;32m${line}\e[0m \e[0;90m[${filename}]\e[0m"
  done
}
