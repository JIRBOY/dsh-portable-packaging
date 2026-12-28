# DSH 0.4.0 / dshmarket 1.89.1 runtime adaptation

This directory and `overlay/tools/` contain the source-level adaptation verified against DSH App/Desktop `0.4.0-rc.1`. It deliberately keeps the local portable kernel at `v0.4.3`; no upstream shell upgrade is required or implied.

## Frozen upstream artifacts

| Item | Verified value |
|---|---|
| DSH App | `0.4.0-rc.1`, npm `latest`, checked 2026-12-28 |
| DSH npm integrity | `sha512-Z255EeeCHrUA7b/4Wp2nR0NvlpqN/rG2Yd3Axci4/7ddnvGd/gsjLcnGjVSIEDp07eav5ZRci3g16hSOmHbJfQ==` |
| Desktop | `0.4.0-rc.1`, official win-x64 feed |
| Desktop installer | 313,304,568 bytes |
| Desktop SHA-512 | `eswAw7EoxHDXS002MVh/NzZAjfIYPGiaDCxJ3ElzQepsGsalbQHPbVnB/dsrl9Q9tGTtXZGaHKFR2yR52FpKVQ==` |
| Node | 24.24.0; satisfies DSH `^24.22.3 || >=26.13.1` |
| dshmarket | 1.89.1; 61 package-directory call sites plus one helper definition, plus shared modules-root coverage |
| Runtime patch SHA-256 | `099a5ff85f55f1393291490caa4006e8fcbfdb9952215f63caf986f8b20c44be` |

Desktop URL: `https://download.deepseek.com/dsh-desk/bin/win-x64/stable/deepseek-harness-0.4.0-rc.1-win-x64.exe`.

## Files

- `verify-shell-1.89.1.patch` — updates the verifier from the pristine v0.4.3 state to the verified 0.4.0/1.89.1 state. It owns the whole `tools/verify-shell.mjs` adaptation, including the portable `LOCALAPPDATA` exception, upstream drain-fix recognition, the 62-site per-file assertion and the modules-root notification check. The kernel patch therefore does not touch this file.
- `overlay/tools/` — asar rewriting, market/fs/pnpm/attachment patches, shared-plugin compatibility/sync logic, update detection and offline self-tests.
- `LICENSE.deepseek-harness.txt`, `LICENSE.dshmarket.txt` — upstream licenses for source anchors and targeted packages.

The market patch is semantic and version-tolerant. Independent review found that the original shared-path coverage missed the self-reload expression `name ?? 'dshmarket'` and the notification modules root. The final patch adds `profileModulesDir`, handles both shapes, and preserves the old-helper upgrade path. Final package-directory totals are `profile.js=12`, `routes.js=18`, 62 total; uncovered informational references fell from 23 to 16.

## Apply

Use the guarded installer from the repository root. It checks pristine v0.4.3 hashes, previews both independent patches, keeps recoverable originals outside the target tree, and copies only text sources:

```powershell
pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root>
pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root> -Apply
```

The two patches touch disjoint files, so their prechecks are valid on a pristine tree. The DSH patch is applied after the kernel patch during installation. No `.cmd` line-ending conversion is performed by the ESM overlay copy.

Do not force the verifier patch onto another dshmarket version without recalculating the per-file counts and rerunning the drain and patch self-tests.

## Verification evidence from the local build

- Real 0.4.0 app and asar fixtures: fs and attachment apply/check/revert passed; reverted asar SHA-256 matched the original byte for byte.
- dshmarket 1.89.1 isolated old-helper upgrade and pristine apply/check/revert/reapply passed; drain self-test 5/5 passed in isolation and in the live tree.
- Web and Desktop `profilePackageDir` now resolve to the real shared dshmarket package with a readable entry file; `profileModulesDir` and `.modules.yaml` resolve to the shared modules directory. This covers the previously refused self-reload preflight path and the notification stat path.
- fs 3/3, pnpm 3/3 and attachment 3/3 fixture tests passed.
- Three profile manifests have identical 30 dependencies and installed versions; enabled bundle sets match after excluding the embedded Desktop host. Four incompatible plugins are disabled with files retained.
- `doctor` passed; update gate 14/14; full verifier 57/58 with only the pre-existing 1,355-file user-tool manifest exclusion.
- Isolated runtime validation passed; Web returned HTTP 200 with title `DeepSeek Harness`; Desktop 0.4.0-rc.1 opened a real window with no new console-error hits, and test processes were closed.
- The installer itself passed dry-run and Apply on a separate minimal pristine tree; installed `verify-shell.mjs` matched the verified build hash, all ESM syntax checks and pure self-tests passed.

A second clean PC, physical exFAT media, login/model calls and online plugin installation remain untested. These checks do not establish those environments.

## Upstream shell boundary

GitHub shell `v1.0.7` was not applied. Its manifest declares DSH `<=0.2.2-rc.2` and includes files outside the local updater whitelist. The verified approach here is to adapt the existing v0.4.3 portable shell directly rather than overwrite its local enhancements.
