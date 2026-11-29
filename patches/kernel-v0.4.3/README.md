# Kernel v0.4.3 portable enhancements

This patch applies the portable-runtime changes used by the verified Windows x64 build to a **pristine** [DSH-Portable-Kernel](https://github.com/Blue-Seventeen/DSH-Portable-Kernel) `v0.4.3` tree.

| Item | Value |
|---|---|
| Upstream tag | `v0.4.3` |
| Upstream commit | `38c0b12320a0d6287a32462647c7ef8490ca0986` |
| Source archive SHA-256 | `06d3a72ebcea65e920be402a03ff38bc24ba9880824ae152d05c5085924e744e` |
| Patch | `portable-enhancements.patch` |
| Patch SHA-256 | `4dfa3e445370d3b2e9c95801c80ab2198c955be4ac7ac2d741f1229fe04d6110` |
| License of upstream portions | MIT, copy in `LICENSE.upstream` |

The patch does not import the upstream tree or any dependency. It changes only:

- `env.cmd` — child-only HOME/DSH/cache/temp redirection, bundled toolchain PATH, no `USERPROFILE` override, portable default workspace.
- `preflight.cmd` — use the bundled PowerShell and honor disabled launch-time update checks.
- `dsh-portable.ps1` — bootstrap the DSH version pinned by `version.json` instead of silently resolving `latest` at build time.
- `tools/verify-shell.mjs` — allow only the exact in-package `LOCALAPPDATA` assignment in `env.cmd`.
- `home/cordis.patch.yml` — bind the PowerShell executor, disable product analytics and put the default workspace under the portable root. The generic snapshot contains no personal theme selection.

## Apply

From a clean kernel checkout or extracted release:

```powershell
git apply --check --whitespace=error patches/kernel-v0.4.3/portable-enhancements.patch
git apply --whitespace=error patches/kernel-v0.4.3/portable-enhancements.patch
```

For a byte-for-byte reproduction of the verified line endings, use the guarded installer instead. It keeps `.cmd` files CRLF and restores LF endings for the patched PowerShell, ESM and YAML sources after application. A direct `git apply` under Windows `core.autocrlf` may normalize those three files differently while remaining functionally valid.

Or use the guarded installer at the repository root:

```powershell
pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root>
pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root> -Apply
```

The installer refuses checksum-modified source files, a different kernel version, a backup inside the kernel tree, and any non-text overlay payload. The first command is a dry run. The second keeps recoverable originals in `<kernel-root>.overlay-backup-<timestamp>`.

## Roll back

The five patched files can be reversed in place:

```powershell
git apply -R --whitespace=error patches/kernel-v0.4.3/portable-enhancements.patch
```

The overlay installer's backup directory also contains every pre-existing patched or overwritten file. Restore from there if the tree has been edited since application.

## Compatibility boundary

This patch targets exactly `v0.4.3`. Do not force it onto another shell version: later kernels can change the bootstrap, environment, verification or update lifecycle. Rebase the patch deliberately and rerun the complete acceptance matrix. The source patch is not a substitute for downloading and verifying the official DSH app, Desktop, Node.js, pnpm, PowerShell, Git, Python or .NET artifacts at build time.
