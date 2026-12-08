#!/bin/bash
# Install or upgrade fzf from git into ~/.fzf, the same layout the fzf role
# uses. ~/.fzf.bash (written by fzf's installer) puts ~/.fzf/bin on PATH and is
# sourced by ~/.bashrc.d/fzf_config.sh.
set -e

INSTALL_DIR="$HOME/.fzf"
FZF_BIN="$INSTALL_DIR/bin/fzf"

# --- Optional colours ---
if [ -f ./colours.sh ]; then
  . ./colours.sh
else
  CYAN="\033[0;36m"
  GREEN="\033[0;32m"
  YELLOW="\033[1;33m"
  MAGENTA="\033[0;35m"
  RED="\033[0;31m"
  NC="\033[0m"
fi

say() {
  printf "%b\n" "$1"
}

# --- Check dependencies ---
for cmd in curl git sed head; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    say "${RED}Missing dependency: ${cmd}${NC}"
    exit 1
  fi
done

# --- Get current fzf version ---
# Check the ~/.fzf install this script manages, not whichever fzf is first on
# PATH (e.g. an apt-installed /usr/bin/fzf).
say "${CYAN}Current fzf version (${FZF_BIN}):${NC}"
CURRENT_VERSION=""

if [ -x "$FZF_BIN" ]; then
  CURRENT_VERSION_FULL="$("$FZF_BIN" --version || true)"
  say "$CURRENT_VERSION_FULL"
  CURRENT_VERSION="$(printf "%s\n" "$CURRENT_VERSION_FULL" | sed -E 's/^([0-9]+(\.[0-9]+)+).*/\1/')"

  # Unparseable output means unknown version; a bare "0.56.3" is still valid.
  case "$CURRENT_VERSION" in
    [0-9]*.[0-9]*) ;;
    *) CURRENT_VERSION="" ;;
  esac
else
  say "${YELLOW}fzf not currently installed in ${INSTALL_DIR}.${NC}"
fi

printf "\n"

# --- Fetch latest release via GitHub API ---
say "${GREEN}Fetching latest fzf release...${NC}"
API_URL="https://api.github.com/repos/junegunn/fzf/releases/latest"

RELEASE_DATA="$(curl -fsSL "$API_URL")"

if command -v jq >/dev/null 2>&1; then
  LATEST_VERSION="$(printf "%s\n" "$RELEASE_DATA" | jq -r '.tag_name' | sed -E 's/^v//')"
else
  LATEST_VERSION="$(printf "%s\n" "$RELEASE_DATA" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"v\{0,1\}\([^"]*\)".*/\1/p' | head -n 1)"
fi

if [ -z "$LATEST_VERSION" ] || [ "$LATEST_VERSION" = "null" ]; then
  say "${RED}Failed to fetch latest fzf version.${NC}"
  exit 1
fi

say "${CYAN}Latest stable version:${NC} ${LATEST_VERSION}"
printf "\n"

# --- Compare versions ---
if [ -n "$CURRENT_VERSION" ] && [ "$CURRENT_VERSION" = "$LATEST_VERSION" ]; then
  say "${GREEN}You already have the latest version (${LATEST_VERSION}) installed.${NC}"
  say "${YELLOW}No update needed.${NC}"
  exit 0
fi

if [ -n "$CURRENT_VERSION" ]; then
  say "${YELLOW}Version mismatch detected: ${CURRENT_VERSION} -> ${LATEST_VERSION}${NC}"
  say "${GREEN}Proceeding with upgrade...${NC}"
else
  say "${GREEN}Installing fzf ${LATEST_VERSION}...${NC}"
fi

printf "\n"

# --- Install/Upgrade fzf ---
# Build the new version beside the old one and swap only once it works, so a
# failed clone or install leaves the current fzf in place.
STAGE_DIR="$(mktemp -d "${INSTALL_DIR}.new.XXXXXX")"
trap 'rm -rf "$STAGE_DIR"' EXIT

say "${GREEN}Cloning fzf ${LATEST_VERSION} from GitHub...${NC}"
git clone --quiet --depth 1 --branch "v${LATEST_VERSION}" https://github.com/junegunn/fzf.git "$STAGE_DIR/fzf"

say "${GREEN}Downloading fzf binary...${NC}"
"$STAGE_DIR/fzf/install" --bin

if [ -d "$INSTALL_DIR" ]; then
  say "${YELLOW}Replacing ${INSTALL_DIR}...${NC}"
  rm -rf "$INSTALL_DIR"
fi
mv "$STAGE_DIR/fzf" "$INSTALL_DIR"

# Writes ~/.fzf.bash with the ~/.fzf paths (PATH, key bindings, completion);
# --no-update-rc leaves ~/.bashrc alone.
say "${GREEN}Running fzf installation script...${NC}"
"$INSTALL_DIR/install" --key-bindings --completion --no-update-rc

printf "\n"
say "${MAGENTA}fzf installed/upgraded successfully.${NC}"
printf "\n"

say "${CYAN}New fzf version:${NC}"
"$FZF_BIN" --version

printf "\n"
say "${YELLOW}Open a new shell to pick it up (~/.fzf.bash adds ${INSTALL_DIR}/bin to PATH).${NC}"
