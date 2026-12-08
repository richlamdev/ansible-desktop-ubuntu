# mise - https://mise.jdx.dev
# Managed by Ansible (mise role). Sourced from ~/.bashrc via ~/.bashrc.d/ as
# 00-mise.sh, ahead of the other scripts there, so they see mise's PATH.
export PATH="$HOME/.local/bin:$PATH"
if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate bash)"
fi
