# mise - https://mise.jdx.dev
# Managed by Ansible (mise role). Sourced from ~/.bashrc via ~/.bashrc.d/
export PATH="$HOME/.local/bin:$PATH"
if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate bash)"
fi
