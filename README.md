# Ansible Playbook for configuring Ubuntu Desktop

## Introduction

This is a collection of roles and configuarions I use for my Ubuntu
desktop/laptop deployment.

This Playbook is designed and tested for Ubuntu 26.04 LTS.  This playbook may
not work on older versions of Ubuntu without modification.

See the [Testing](#testing) section for instructions on how to test this
playbook and/or specific roles


## Requirements

1) Basic knowledge of Ansible

2) Ubuntu 26.04 (may work on other apt based distros with modification)

3) Software: ansible, git, openssh-server, vim-gtk3 (vim or vim-gtk3 is not
strictly required, but is required if the vim role is executed)

4) Ensure classic sudo is used in lieu of the new rust version of sudo.
`sudo update-alternatives --config sudo`
   Choose sudo classic to ensure proper execution.

5) Ensure ansible community modules are installed. See below for instructions.

6) Outbound HTTPS to the upstream release servers: most developer tools are
installed by [mise](https://mise.jdx.dev) (see the [mise](#mise) role), not
from apt.  Besides github.com this includes nodejs.org, go.dev,
releases.hashicorp.com (terraform, vault), dl.k8s.io (kubectl),
awscli.amazonaws.com (aws-cli) and pypi.org (bandit, yamllint).


## Instructions

*This assumes a new/fresh installation and the execution of this playbook
is on the target machine (localhost).  Of course, this playbook can be executed
to a remote host, if needed.  This also assumes the user indicated
below by \<username\> belongs to the sudo group.  Additionally, this assumes
the user's primary group on the host and target machine(s) are the same.*

1. Install required software for this playbook.\
`sudo apt update && sudo apt install ansible git openssh-server vim-gtk3 -y`
`ansible-galaxy collection install community.general`

2. Clone ansible-desktop-ubuntu repo.\
`git clone https://github.com/richlamdev/ansible-desktop-ubuntu.git`

3. Generate SSH key pair for localhost.\
`cd ansible-desktop-ubuntu/scripts`

The following script will generate a new SSH key pair for localhost and copy
the public key to ~/.ssh/authorized_keys.  This will allow authentication
via SSH key.\
`./gen_ssh_key.sh`

Alternatively, if password authentication is preferred, install sshpass.\
`sudo apt install sshpass`

** *Limit use of sshpass for setup only, due to potential security issues. * **

Note: Be aware /role/base/tasks/ssh.yml will update the sshd_config indirectly
by the configuration file placed in /etc/ssh/sshd_config.d/, this will disable
SSH password authentication; consequently, making SSH key-based authentication
a hard requirement.

4. Amend inventory file if needed, default target is localhost.

5. Amend main.yml file for roles (software) desired.

* The majority of third party packages are separated into roles, this was
setup this way to allow convenient inclusion/exclusion of roles as needed by
commenting/uncommenting roles in main.yml at the root level of the repo.

6. To run the playbook use the following command:\
`ansible-playbook main.yml -bKu <username> --private-key ~/.ssh/<ssh-key>`
  * enter SUDO password. (assumes user is a member of the sudo user group)

To run the playbook via local connection, use the following command:\
`ansible-playbook main.yml -K -c local --skip-tags test-vars`
  * enter SUDO password. (assumes user is a member of the sudo user group)

To run the playbook using SSH password authentication, use the following
command:\
`ansible-playbook main.yml -bkKu <username>`
  * enter SSH password
  * enter SUDO password. (assumes user is a member of the sudo user group)

7. Where privilege escalation is not required, the packages or configuration is
installed on the target host(s) in the context of \<username\> indicated.


## Role Information

The majority of roles are self explantory in terms of what they install.

All roles are tagged with the same name as the role.  If you want to execute
a specific role, you can use the following command:\
`ansible-playbook main.yml -bKu <username> --private-key ~/.ssh/<ssh-key> --tags <role-name>`
or\
`ansible-playbook main.yml -K -c local --tags <role-name>`

Roles run in the order listed in `main.yml`.  Roles that only add a vendor
apt repository and install its package are not described below: alacritty,
brave, chrome, ghostty, librewolf (see `roles/librewolf/README.md`),
microsoft (Edge and VS Code), mullvad (Mullvad Browser), opera,
signal-desktop, sublime-text, wireshark and yubico.  alacritty and ghostty
also install their config file.

Two roles in `roles/` are not referenced by `main.yml` and do not run:
`ufw` (a vendored third-party role) and `vivaldi`.

Additional information for the following roles:

* apt-sources-arcustech
  * adds the arcuslayer mirror as primary apt source, if it responds;
    otherwise only the default Ubuntu archive is configured
  * default apt source is fallback apt source
  * this is a personal preference for me; set `arcus_mirror_enabled: false`
    to skip the mirror
  * find your fastest/closest mirror [here](https://launchpad.net/ubuntu/+archivemirrors)

* unattended-upgrade-override
  * attempt to make unattended-upgrades work similar to
    `sudo apt update && sudo apt dist-upgrade -y`
  * set to reboot at 0400hrs every morning, but only if no user is logged in

* base
  * apt-packages.yml - list of packages to install via apt (`apt dist-upgrade`
    and autoremove run under the `upgrade` tag); enables clamav-daemon
  * snap.yml - installs chromium as a snap; `snap refresh` under the
    `upgrade` tag
  * ssh.yml - configures ssh server & client; disables password authentication
  * security.yml - disables IPv6 via the kernel command line in GRUB
  * optimize.yml - purges avahi, whoopsie, apport and openvpn; stops the
    Evolution data server helpers from starting
  * powersave.yml - monitor blanking script, ignore lid close, and makes Xorg
    the GDM default instead of Wayland
  * keychron.yml - enables keychron keyboard shortcuts
  * screenshot-mover - automatically moves screen shots from ~/Pictures/Screenshots to ~/Desktop
                       (imo, this is a silly way to do this, but in the absence of being able to configure the default save directory, this is a workaround)
    * runs as a systemd user service through a standalone `uv` in
      `~/.local/bin/uv`, installed and updated by this task, not by mise:
      the service has no shell, so it cannot see mise's PATH
  * autostart.yml - autostarts signal-desktop, ghostty, google chrome,
    KeePassXC, pactl, ssh-agent and the gnome-keyring SSH agent
  * ufw.yml - adds a ufw rule limiting port 22 to 192.168.0.0/16 (ufw
    itself is installed by apt-packages.yml).  It does **not** enable ufw or
    set a default policy;
    run `sudo ufw enable` yourself (the default incoming policy is deny)
  * sudo-cache.yml - lets the sudo credential cache persist across the
    sessions ansible-core 2.19+ opens (`sudo-cache` tag)

* bitwarden
  * installs the Bitwarden desktop AppImage from GitHub releases into
    `~/.local/bin`, verified against the release's sha256 digest, with a
    desktop entry and icon
  * `bitwarden_version` defaults to `latest`; also runs under the `upgrade` tag
  * set `bitwarden_chromium_sandbox: true` to keep the Chromium sandbox: the
    role then installs an AppArmor profile for the AppImage instead of
    launching it with `--no-sandbox`

* keepassxc
  * installs the KeePassXC AppImage from GitHub releases into
    `~/.local/opt/keepassxc`, verified against the published digest, and
    symlinks it into `~/.local/bin`; only the current AppImage is kept
  * deploys `keepassxc.ini`; close KeePassXC first, as it rewrites its
    config on exit
  * the download/upgrade step also runs under the `upgrade` tag

* mise
  * installs [mise](https://mise.jdx.dev) to `~/.local/bin/mise` and uses it
    to install, as the local user, the developer tools that used to have
    their own roles or installers (aws, fnm, go, kubernetes, pyenv, uv, zig):

    | tool | | tool | |
    |---|---|---|---|
    | aws-cli | latest | node | lts |
    | aws-sam-cli | latest | python | latest |
    | gh | latest | terraform | 1.15 |
    | go | latest | trivy | latest |
    | kubectl | latest | uv | latest |
    | kubeconform | latest | vault | latest |
    | lazydocker | latest | zig | latest |
    | lazygit | latest | | |
    | neovim | latest | | |

    plus the linters and fixers the vim role's ALE config calls: black,
    bandit, kubescape, ruff, stylua, yamlfmt and yamllint
  * the list is `mise_tools` in `roles/mise/defaults/main.yml`; the role
    writes it to `~/.config/mise/config.toml` (the global config) and runs
    `mise install` for each entry.  The role overwrites that file on every
    run, so change tools through `mise_tools`, not by editing the file or
    with `mise use -g`
  * to change a version, edit `roles/mise/defaults/main.yml`, or override
    `mise_tools` in your inventory or as extra vars.  An override replaces
    the whole dictionary, not single entries: copy the full list from the
    defaults file and change what you need, or every tool you leave out is
    dropped from the config
  * tools missing from the [mise registry](https://mise.jdx.dev/registry.html)
    need a backend prefix, e.g. `pipx:bandit` or `aqua:kubescape/kubescape`
  * shell activation is deployed to `~/.bashrc.d/00-mise.sh`.  The `00-`
    prefix makes `.bashrc` load it before `custom_bash.sh`, whose kubectl,
    aws and terraform completions need the mise-managed binaries on PATH
  * per-project versions go in a `mise.toml` (or `.tool-versions`) in the
    project; mise switches when you `cd` into it.  `.node-version`, `.nvmrc`
    and `.python-version` - the files fnm and pyenv read - also work, because
    the role enables them for node and python
    (`mise_idiomatic_version_file_tools`)
  * `mise_version` defaults to `latest`; set it to pin mise itself
  * the `upgrade` tag updates the mise binary and runs `mise upgrade`, which
    moves every tool to the newest release its version spec allows
    (`latest` tracks new releases, `1.15` stays on 1.15.x).  It does not
    rewrite the config or install newly added tools; that needs `--tags mise`.
    It is skipped, with a message, if mise is not installed yet
  * an optimized python is not a separate step: mise's default precompiled
    python ([python-build-standalone](https://github.com/astral-sh/python-build-standalone))
    is already built with PGO and LTO.  To compile from source instead:
    `MISE_PYTHON_COMPILE=1 mise install python@<version>`
  * migrating a machine that ran an earlier version of this playbook:
    * run `ansible-playbook main.yml -K -c local --tags mise,env` once.  Earlier
      versions of the mise role ran as root; this run hands
      `~/.config/mise`, `~/.local/bin/mise` and `~/.local/bin` back to you,
      writes the new config, and replaces `~/.bashrc.d/mise.sh` and
      `pyenv.sh` with `00-mise.sh`
    * mise's binaries come first on PATH in interactive shells, but the old
      installs are not removed and can still be picked up by scripts and
      services.  Use `type -a <tool>` to see what remains, e.g.
      `/usr/local/go`, `/usr/local/bin/fnm`, `/usr/local/aws-cli`, `~/.pyenv`,
      and terraform/vault apt packages from the HashiCorp repo
    * for zig, set `mise_remove_legacy_zig: true`; the role removes the old
      `~/.local/share/zig` tree and its `~/.local/bin/zig` link only when
      `mise which zig` resolves

* dev-tools
  * installs development packages via apt: build-essential, gcc, git, gitk,
    gron, httpie, jq, make, miller, minisign, pipx, python3-venv, shellcheck,
    shfmt, universal-ctags
    * languages and CLI tools (go, node, python, uv, ...) come from the
      [mise](#mise) role, not this one
  * installs the [Rust](https://www.rust-lang.org/tools/install) toolchain via
    rustup for the local user (`rust` tag)
    * `rust_channel` defaults to `stable`; also `rust_components`,
      `rust_targets` and `rust_profile` in `roles/dev-tools/defaults/main.yml`
    * rustup adds `~/.cargo/env` to `~/.profile`; its `.bashrc` edit is
      overwritten by the env role, so cargo is on PATH from the login shell
    * `rustup self update` and `rustup update` run under the `upgrade` tag
      (skipped, with a message, if rustup is not installed yet)
  * installs `sandbox-creds.sh` / `sandbox-creds-delete.sh` to
    `~/.local/bin/<user>/`, used by the `acg` / `acg-clear` shell functions
    to set and clear temporary AWS sandbox credentials

* hashicorp
  * adds the HashiCorp apt repo and installs vagrant
  * terraform and vault come from the mise role

* git
  * installs a more up-to-date version of git in lieu of the default
    distribution version, from the
    [git-core PPA](https://launchpad.net/~git-core/+archive/ubuntu/ppa)

* disable-local-dns
  * disables local dns on the target host
    (again this is a personal preference, as my network DNS server handles
    DNS lookup and filtering)
  * this role is executed last, as a dns service restart is required; the
    restart will take too long and cause the following playbook role(s) to fail
    (a delay could be added, but that adds unnecessary execution time for the
    playbook)

*NB: install either docker-cli-only OR docker-desktop-dependency depending on
your requirements.  docker-cli-only is enabled in main.yml by default.*

* docker-cli-only
  * installs the docker engine for CLI use only.  You may
    experience conflicts if you install docker-desktop as well.
  * installs following:
    * docker-ce
    * docker-ce-cli
    * containerd.io
    * docker-buildx-plugin
    * docker-compose-plugin
  * creates docker group and adds the current user to it
  * sets `kernel.apparmor_restrict_unprivileged_userns=0` (see below)

* docker-desktop-dependency
  * installs docker-ce-cli (required for Docker Desktop)
  * creates docker group and adds the current user to it
  * install [docker-desktop](https://docs.docker.com/desktop/install/linux-install/) for remainder of local docker setup
  * sets `kernel.apparmor_restrict_unprivileged_userns=0`, which Docker
    Desktop needs on Ubuntu 24.04 and later; see the
    [prerequisites section](https://docs.docker.com/desktop/install/ubuntu/#prerequisites)

  * Additional references:
    * [Github Issue #209](https://github.com/docker/desktop-linux/issues/209)
    * [reddit thread](https://www.reddit.com/r/docker/comments/1c9rzxz/cannot_get_docker_desktop_to_start_on_ubuntu_2404/)
    * [restricted unprivileged user namespace](https://ubuntu.com/blog/ubuntu-23-10-restricted-unprivileged-user-namespaces)

* env
  * installs xclip and wl-clipboard for copy and paste and maintain
    compatibility between X11 and Wayland environments
  * setups personal preferences for bash shell
    * configures .bashrc to read all shell scripts from ~/.bashrc.d/
      to set environment.  They load in alphabetical order:
      `00-mise.sh` (mise role), `custom_bash.sh`, `fzf_config.sh` (fzf role),
      `git_bash_ps1.sh`
    * `custom_bash.sh` holds aliases, helpers and completions (kubectl, aws,
      terraform, vagrant, pipx), and puts `$GOPATH/bin` (default `~/go/bin`)
      on PATH so binaries from `go install` are found
    * removes `~/.bashrc.d/pyenv.sh` left by earlier versions: python now
      comes from mise, and pyenv's shims would shadow it
  * `bshow` lists every alias and function defined in .bashrc and ~/.bashrc.d
  * adds modular gitconfig configuration to separate public vs sensitive git
    information
      * adds .gitconfig-private-example to $HOME
        * change contents to include your user name and email and rename this
          file to .gitconfig-private

* firefox
  * removes the snap version and installs the binary from Mozilla

* fzf
  * installs [fzf](https://github.com/junegunn/fzf), the command line fuzzy
    finder, from its git repo into `~/.fzf`, at the latest release
  * adds fzf bash configuration to ~/.bashrc.d/fzf_config.sh, which is loaded by
    .bashrc as documented in the env role
  * fzf is required for [fzf.vim](https://github.com/junegunn/fzf.vim)
  * bash function `se` (in fzf_config.sh) is for fast directory navigation at
    the CLI, refer to [fzf explorer](https://thevaluable.dev/practical-guide-fzf-example/)
    (this is slightly different from the built in alt-c command provided with fzf)
  * runs under the `upgrade` tag: an outdated `~/.fzf` is replaced with the
    latest release.  The version is read from `~/.fzf/bin/fzf`, so an apt
    `fzf` elsewhere on PATH does not affect it

* vagrant-libvirt
  * installs libvirt/qemu and the vagrant-libvirt plugin, and adds the user
    to the libvirt and kvm groups (log out and back in afterwards)
  * Vagrant is installed by the hashicorp role

* vim
  * installs customization only, does not install vim (vim-gtk3 is installed
    by the base role)
    * optional: compile and install vim with this [script](https://github.com/richlamdev/vim-compile)
  * ALE runs these linters and fixers, all installed by other roles:
    * mise role: black, bandit, kubeconform, kubescape, ruff, stylua,
      terraform, trivy, yamlfmt, yamllint
    * dev-tools role (apt): jq, shellcheck, shfmt
    * a missing tool is skipped by ALE; check with `:ALEInfo`
  * the yamllint config ALE uses is installed to
    `~/.config/yamllint/config.yaml`
  * codeium, now known as windsurf, is optional.  The status line only shows
    it when the plugin is loaded, so to drop it just remove the plugin:
    ```rm -rf ~/.vim/pack/Exafunction```
    and remove the "install Codeium plugin" task from the vim role so the
    next run does not reinstall it

  * installs following plugins:
    * [ALE](https://github.com/dense-analysis/ale)
    * [codeium](https://github.com/Exafunction/windsurf.vim)
    * [fzf.vim](https://github.com/junegunn/fzf.vim)
    * ~~[Github copilot](https://github.com/github/copilot.vim)~~ (use codeium)
    * [hashivim](https://github.com/hashivim/vim-terraform)
    * [indentLine](https://github.com/Yggdroot/indentLine)
    * [molokai-dark colorscheme](https://github.com/pR0Ps/molokai-dark)
    * [monokai colorscheme](https://github.com/sickill/vim-monokai)
    * [nerdtree](https://github.com/preservim/nerdtree)
    * [tagbar](https://github.com/preservim/tagbar)
    * [vim-fugitive](https://github.com/tpope/vim-fugitive)
    * [vim-gitgutter](https://github.com/airblade/vim-gitgutter)
    * [vim-unimpaired](https://github.com/tpope/vim-unimpaired)
    * [vimwiki](https://github.com/vimwiki/vimwiki)
    * [personal/custom .vimrc](https://github.com/richlamdev/ansible-desktop-ubuntu/blob/master/roles/vim/files/.vimrc)


## System Updates

The command to keep your system up to date, execute from the root of this repo:

```bash
ansible-playbook main.yml --ask-become-pass -c local --tags upgrade
```
This essentially executes the following:

1. `sudo apt update && sudo apt dist-upgrade -y`
2. `sudo apt autoremove -y && sudo apt autoclean` (not really an update, but
   removes old packages)
3. `sudo snap refresh`*
4. mise: updates the mise binary, then `mise upgrade` - aws-cli, aws-sam-cli,
   gh, go, kubectl, kubeconform, lazydocker, lazygit, neovim, node, python,
   terraform, trivy, uv, vault, zig and the ALE linters
5. `rustup self update && rustup update`
6. fzf, Bitwarden and KeePassXC: installs the latest release if newer

*while snap package mangement is controversial - tradeoff of manual updates
and convenience...

Upgrade specific packages, not upraded via apt, snap or mise:

* If Docker Desktop, is installed.  Start Docker Desktop, click "Settings",
  then "Software updates", then "Check for updates", then Download and install
  updated Docker Desktop.
  `sudo apt update && sudo apt install ./docker-desktop-<version>-<arch>.deb`


## Idempotency

The majority of this playbook is idempotent.  Minimal use of Ansible shell or
command is used; and when they are used, all attempts have been made to ensure
idempotency.

## Testing

Ensure the roles from this repo have been successully installed:
`dev-tools`
`hashicorp` - vagrant package particularly
`vagrant-libvirt`

Ensure the [vagrant-ubuntu](https://github.com/richlamdev/vagrant-ubuntu) repo
is installed (cloned) at the same level as the ansible-desktop-ubuntu repo.

The structure should be:

git-repos\
├── ansible-desktop-ubuntu\
└── vagrant-ubuntu

This will ensure the Makefile correctly points to the correct location to
ensure testing will work.

Use the command `make help` for a basic list of commands.

### Quick test

Use `make bootstrap` - which will spin up a Ubuntu VM, which you can use
to test any role (or all) in the playbook. `make apply ARGS="--tags <role-name>"`

IE: To test alacritty role:

`make apply ARGS="--tags alacritty"`

Use `make ssh` to login to the VM and check if the package was installed.
Type `exit` to exit the VM and after testing is complete,
use `make destroy` to remove the VM


## Scripts

Scripts in `scripts/` are not run by the playbook.

1. gen_ssh_key.sh - generates a new SSH key pair for <target> and copies
the public key to ~/.ssh/authorized_keys.  In the case the target is not
localhost, then keys are placed in ~/.ssh/keys/<target>

2. desktop_setup.sh - restore dconf settings.
  - this script essentially saves/loads desktop settings using dconf, things
    like terminal settings, icons, keyboard shortcuts etc.
  - this could be configured via ansible, but this way is quick and easy,
    and I just haven't gotten around to porting it to ansible
  - `./desktop_setup.sh save` - save current dconf settings to dconf-settings.ini
  - `./desktop_setup.sh load` - load current dconf settings from dconf-settings.ini

3. check_ssh_auth.sh - checks for SSH authentication methods against a host
Eg: `./check_ssh_auth.sh localhost`

4. cli_setup.sh - copies the vim role's .vimrc to your home directory,
without running the playbook.

5. qemu-vm.sh - creates and starts a QEMU VM from an ISO or qcow2 disk.
`./qemu-vm.sh <iso-or-disk.qcow2> <install|start> [options]`

`upgrade-scripts/fzf_upgrade.sh` upgrades the `~/.fzf` install outside
Ansible (the fzf role does the same under the `upgrade` tag).  It builds the
new version next to the old one and only replaces it once that succeeds.


## Random Notes, General Information & Considerations

1. For further information regarding command line switches and arguments above,
please see the [Ansible documentation](https://docs.ansible.com/ansible/latest/cli/ansible-playbook.html),
alternatively read my [ansible-misc github repo](https://github.com/richlamdev/ansible-misc.git)

2. Review the base role for potential unwanted software installation/
configuration.  The majority of the software within the base role is software
available via the default apt repositories.  Other software are some git repos,
keychron keyboard setup, and screen blanking short-cut key enablement.
Furthermore the roles env and vim are personal preferences.

3. Appropriate GPG keys are added to /usr/share/keyrings/ folder for third
party apt packages, and referenced within repos, per deprecation of apt-key as
of Ubuntu 22.04.

4. The organization of this ansible repo has become a little messier than
preferred.  TODO: Clean it up to be more organized / readable / reusable.
