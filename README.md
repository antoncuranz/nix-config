# nix-config

## Secrets and CI

`secrets/secrets.enc.json` is encrypted with sops and age for the
Serverton host key and the owner's recovery key. Back up the recovery key
separately; CI needs neither private key. The SSH public keys used by NixOS
are in `public-keys.nix`. The previous git-crypt encrypted Samba
initialization script is preserved as the encrypted JSON value
`initSambaScriptBase64`.

On the Mac, install sops and age and keep the recovery key at
`~/.config/sops/age/keys.txt`. On macOS, sops only looks there if it is told
to (its default is `~/Library/Application Support/sops/age/keys.txt`), so set
`SOPS_AGE_KEY_FILE`. Check decryption without printing secrets:

```sh
export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
sops --decrypt secrets/secrets.enc.json >/dev/null
```

Edit encrypted values with `sops secrets/secrets.enc.json`. To recover the
old Samba script, decrypt the `initSambaScriptBase64` field and base64-decode
it into a private location; it may contain sensitive information. Git history
still contains git-crypt ciphertext and requires the original key.

### First deployment to Serverton

The system uses the persisted host key at
`/persist/etc/ssh/ssh_host_ed25519_key`. Keep a secure backup: if the host
key changes, use the recovery key to add the new host's age recipient with
`sops updatekeys` before deploying. The key and `/persist` must be available
before user creation.

The initrd notification credentials must exist **before** installing the
first boot entry. On Serverton, from a checkout containing the new encrypted
file, run as root:

```sh
nix shell nixpkgs#sops nixpkgs#ssh-to-age --command ./scripts/provision-initrd-secrets.sh secrets/secrets.enc.json
```

Then build and switch the configuration. Run the provisioning command again
**before** a rebuild whenever those Pushover values change. This copies the
current Pushover values to protected files on the encrypted filesystem; the
bootloader appends them to the initrd outside the Nix store. They are readable
from the unencrypted boot partition, including in old boot generations.
These are the same credentials as the normal failure notification. Using a
separate token would require separate encrypted values and provisioning logic.

For a fresh install, restore the persistent host key and provision these files
under the target's `/persist` before installing the boot entry. Alternatively,
add the new host key as a sops recipient using the recovery key and re-encrypt
the file first. Never put a private key in the repository or Nix store.

### Automatic deployment

After the first manual deployment, Comin polls this repository's `main`
branch every 10 minutes and switches Serverton to new commits. Its state is
persisted in `/persist/var/lib/comin`; no testing branch is enabled. GitHub CI
and Comin run independently: Comin does not wait for checks or for Cachix to
finish uploading. Require successful checks before merging changes.

Merge this configuration into `main` before the first switch. If Comin is
started from an unmerged branch, it will instead deploy the current `main`
branch. Provision the initrd credentials before that first switch and before
merging changes to the Pushover credentials, as described above.

### Cachix

The public `antoncuranz` Cachix cache uses a write token stored as the
repository Actions secret `CACHIX_AUTH_TOKEN`. Pull requests from this
repository and pushes to `main` upload the Serverton, macbook, and workbook runtime closures.
Forked pull requests build using the public cache without an upload token.
Serverton, macbook, and workbook use this cache after activating their
configurations. Review Nix store contents for secrets before publishing; a
binary cache is not a secret store.

CI runs sbomnix's vulnxscan against the Serverton runtime closure and lists
potential vulnerabilities in the run summary. The `serverton-vulnxscan`
artifact contains the full CSV, runtime dependency graph, patch evidence, and
scanner log. The summary highlights critical findings with a scanner-reported
fix version; this does not establish that a fix is available in Nixpkgs or that
the reported package is affected. Other findings remain in the artifact. The
report is informational: results can include false positives and miss vulnerabilities.
Vulnxscan combines Grype, OSV, and vulnix; a finding reported only by vulnix
may still be a name-matching false positive. Findings do not fail the job.

### Forgejo runner

Serverton runs one Forgejo Actions runner for `git.cura.nz`
(`nixos/forgejo-runner`, unit `forgejo-runner-default`). It advertises three
labels:

- `nix` is a `host` executor. Jobs run on Serverton without containers, share
  the Nix store and can use `/dev/kvm`. The systemd service sandbox is the only
  isolation, so register it only for repositories whose writers are trusted.
- `podman` and `podman-kvm` are container labels
  (`docker://docker.gitea.com/runner-images:ubuntu-26.04`) backed by rootful
  Podman. Both share the runner-level container options: `/dev/kvm`,
  `/dev/net/tun`, `NET_ADMIN`, `NET_RAW`, `/var/lib/vyos-lts` and
  `net.ipv4.ip_forward=0`. The TUN device and `NET_ADMIN` let the VyOS
  integration lab create TAP interfaces inside the job container's network
  namespace; `NET_RAW` lets the harness inject and observe frames with
  `AF_PACKET`; forwarding is disabled so a lab router cannot use the container
  uplink. The options apply to both labels, so the `podman` checks job receives
  them too. They do not inherit the host Nix store or `hostPackages`. The Podman
  socket is used for the runner connection and is mounted into job containers at
  `/var/run/docker.sock` (`container.mountDockerSocket = true`). This gives jobs
  root-equivalent access to the host Podman daemon, so this runner is for
  trusted workflows only. Podman's Docker API does not provide BuildKit;
  `docker buildx` needs a `docker-container` builder
  (`docker/setup-buildx-action`) or the workflow should use `podman build` and
  `podman push`. The label names are scheduling selectors; every `docker://`
  label on this runner uses Podman.

The runner settings live in `nixos/forgejo-runner/default.nix`; the host sets
the image, device options and state-directory exposure through
`forgejoRunner.container` in `hosts/serverton/default.nix`. With
`container.mountStateDirectories = true`, each `stateDirectories` entry is
bind-mounted into containers at the same `/var/lib/<name>` path.

To register the runner, choose **Create new runner** in the repository's Actions
settings on `git.cura.nz`. Put the displayed UUID into `forgejoRunner.uuid` in
`hosts/serverton/default.nix`, and the token into the encrypted file as
`forgejo-runner/token`:

```sh
SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt \
  sops set secrets/secrets.enc.json '["forgejo-runner"]["token"]' '"<token>"'
```

Add the secret **before** merging. Comin deploys `main`, and activation fails if
the secret is missing. Labels come from the configuration, not from the
registration dialog, so adding the `podman`/`podman-kvm` labels does not require
a new runner registration or token.

In this deployment `stateDirectories = [ "vyos-lts" ]`, so containers see
`/var/lib/vyos-lts`, including the existing `vyos-config-cache` subdirectory.
The state directories are created by the runner's DynamicUser and persisted
through `/var/lib/private`; no `/cache` copy or migration is needed. Rootful
Podman writes root-owned files there, so the old host-based writer may not be
able to modify them after a container job; retire the host writer before
relying on container jobs. Podman image storage is persisted at
`/var/lib/containers`. Dynamic-user state is under `/var/lib/private`,
persisted as a whole with mode 0700 because systemd rejects a more permissive
parent directory. `forgejoRunner.stateDirectories` is the general mechanism for
persistent job data; `container.mountStateDirectories` makes those directories
available to containers.

The `ubuntu-latest` label used by the vyos-lts checks workflow is not provided
by this host. A job can target `podman` instead, but it will also get `/dev/kvm`
and the state-directory mounts; use a separate runner for generic container
jobs without those.

## Installation

```bash
sudo passwd root # via KVM
ssh root@192.168.x.y

bash <(curl -s https://raw.githubusercontent.com/ant0ncuranz/nix-config/main/install.sh)

# run init scripts
```

## macOS Installation

```bash
# install nix
curl -L https://nixos.org/nix/install | sh

# bootstrap
nix --extra-experimental-features nix-command --extra-experimental-features flakes run nix-darwin -- switch --flake '/Users/ant0n/Developer/nix-config#macbook'

# update
rebuild
```


### AeroSpace development builds

Run **Build AeroSpace snapshot** from the repository's Actions tab with the
full SHA of the desired commit on AeroSpace's `main` branch. The workflow
builds the upstream app and CLI with Xcode, publishes a prerelease ZIP, and
prints an `aerospace.devBuild` pin in the run summary.

Copy the pin into `darwin/default.nix` for both Macs, or into
`hosts/macbook/default.nix` or `hosts/workbook/default.nix` for one Mac, then
rebuild that host. Remove the pin to select AeroSpace from Nixpkgs again.

### Orca settings

Home Manager writes `~/.config/orca/managed-settings.json` from
`darwin/orca/default.nix`. The Orca fork reads it at startup and overlays the configured settings on its
local profile. Restart Orca after changes. Plugin updates remain automatic;
app update checks may still run. The disabled agent list must be extended when
new agents are added. Only put non-secret, valid Orca settings in this file.


### Flake updates

The daily update workflow opens a pull request when inputs change. Configure
`GH_TOKEN_FOR_UPDATES` as an Actions secret with a fine-grained token that has
repository Contents and Pull requests read/write access. Its identity triggers
CI for the update PR. A second daily workflow does the same for the locally
packaged `lighter` and `orca` (my Orca fork) on `update-lighter` and
`update-orca`. Pull requests from these branches and `update-flake-lock` are
automatically squash merged after all three builds and cache uploads pass.
Enable auto-merge in repository settings and
require the build checks on `main` through branch protection or a ruleset;
any additional required checks or reviews also need to pass. Merging deploys Serverton
through Comin, as described above.

The Serverton vulnerability summary sorts individual CVEs by CVSS v3 base
score, with missing scores listed last. These scores are informational and do
not block an update.
