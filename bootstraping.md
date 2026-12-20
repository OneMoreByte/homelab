# Bootstrapping

## Kubernetes cluster from scratch

```
mise run bootstrap <cluster>      # falinks or wailord
```

This runs the three tasks below in order (a native mise task list in `mise.toml`). It asks for confirmation once so you can push the
re-encrypted secrets, because Flux reads everything from GitHub.

### Prerequisites

- Tools: `mise install` provides `talosctl`, `kubectl`, `helm`, `yq`, `sops`,
  `age` (>= 1.3) and `flux-operator` (see `[tools]` in `mise.toml`). `topf` and
  `age-plugin-yubikey` aren't in mise's registry, so install those with your
  system packages.
- Your yubikey (it decrypts `talos/<cluster>/secrets.yaml` and every app secret)
- Nodes booted from the Talos image and reachable at the IPs in
  `talos/<cluster>/topf.yaml` (maintenance mode for a fresh install)
- A clean git tree on `main`, with `origin` pointing at GitHub

### Why this order

- **No CNI, no kube-proxy.** Talos is configured without Flannel and with
  kube-proxy disabled, so nodes stay NotReady until Cilium is installed.
  Cilium is also deployed by Flux, but Flux can't run without a CNI, so Cilium
  is installed by hand first.
- **Flux needs the SOPS key.** Every app Kustomization decrypts with the
  `sops-age` secret, so it has to exist before the first sync.
- **Flux syncs from GitHub.** Re-encrypted secrets must be pushed before Flux
  is installed, or it will try to decrypt with the new key against files
  that still use the old one.

### 1. `mise run talos-bootstrap <cluster>`

1. `topf apply --auto-bootstrap` (config + etcd bootstrap; post-apply health
   checks are skipped because nodes can't go Ready without a CNI)
2. `topf talosconfig` (saves talosconfig)
3. `talosctl --context <cluster> kubeconfig --force`, which merges into your
   default `~/.kube/config`. It replaces this cluster's `admin@<cluster>`
   entries (a rebuilt cluster has a new CA) and leaves every other context
   alone. The tasks switch your current context to the cluster they're working on.
4. Applies the Gateway API / policy CRDs listed in the cilium app's
   `kustomization.yaml`, then `helm upgrade --install cilium`.
   Chart version, repo and values are read from `flux/clusters/<cluster>/kube-system/cilium`,
   so Renovate bumps and Flux use the same source. The release name and
   namespace (`cilium`, `kube-system`) match the HelmRelease, so Flux adopts it.


### 2. `mise run sops-bootstrap <cluster>`

1. Generates a **new** age key. 
2. Creates `sops-age` in `flux-system` (key name `age.agekey`). The private key
   is never written to disk.
3. Replaces the cluster recipient in `flux/clusters/<cluster>/.sops.yaml`. The
   two yubikey recipients stay.
4. `sops updatekeys` on every encrypted file in `flux/clusters/<cluster>`.
   Expect a PIN/touch prompt per file.

It does nothing if `sops-age` already exists (`--force` rotates the key).
The key is **not backed up**; losing the cluster means generating a new one,
which is the point of this task. **Commit and push the result.**

### 3. `mise run flux-bootstrap <cluster>`

Checks that the tree is clean and pushed, then installs `flux-operator` and
`flux-instance` from their OCI charts with the values files in
`flux/clusters/<cluster>/flux-system/`, and waits for the FluxInstance and the
`apps` ResourceSet. The FluxInstance syncs
`flux/clusters/<cluster>/flux-system/apps`, which creates every namespace and
app Kustomization. Release names match the HelmReleases so Flux adopts them.

#### Recovering Flux on a running cluster

Run only this task when the cluster is fine but Flux is gone:

```
`mise run flux-bootstrap <cluster> -- --clear-stuck`
```

If a FluxInstance or ResourceSet was deleted while the operator was gone, it
sits Terminating on its finalizer, and a restarted operator would finish the
delete and uninstall Flux again. `--clear-stuck` removes those finalizers first.
Without the flag the task stops and lists them.

**Moving flux-operator or flux-instance between Kustomizations** (or deleting
them from the path an owning Kustomization syncs) prunes them. Do that only
after annotating them `kustomize.toolkit.fluxcd.io/prune: disabled` or with
the old owner at `prune: false`.

### Open questions

- `talos/shared/all/03-registry-mirrors.yaml` sends pulls through
  `harbor.jsck.network`, and Harbor runs on falinks. On a cold start nodes
  need to fall back to the upstream registries. Check this before a full
  rebuild.

## ZFS pool creation

Get the drives. You can do it like this:

```
fdisk -l
# Then use that info here
ls -la /dev/disk/by-id/
```

In the past (Aug 2022) this is what I ran to create the pools:

producers zfs hdd

```
zpool create -f store \
    -o ashift=12 \
    raidz \
    /dev/disk/by-id/wwn-0x5000c500db36e105 \
    /dev/disk/by-id/wwn-0x5000c500db36e802 \
    /dev/disk/by-id/wwn-0x5000c500db36eda6 \
    /dev/disk/by-id/wwn-0x5000c500e344c173 \
    raidz \
    /dev/disk/by-id/wwn-0x50014ee26803ce4d \
    /dev/disk/by-id/wwn-0x50014ee26803d01e \
    /dev/disk/by-id/wwn-0x50014ee2bd597ee6 \
    /dev/disk/by-id/wwn-0x50014ee2bd59a2cd
    zfs set compression=on store
    zfs set relatime=on store
```

