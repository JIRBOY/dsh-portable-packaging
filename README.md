# DSH Portable Packaging

An open-source method **and source overlay** for building a Windows x64 DeepSeek Harness portable bundle that runs without host-installed Node.js, dsh, PowerShell, Git, Bash, Python or .NET SDK.

The repository publishes the actual portable-runtime patch used by a verified build, the original portable-tool source, a C# launcher template and the verification method. It does **not** contain DeepSeek binaries, dependency trees, runtime caches, user skills, credentials, sessions, browser profiles, personal configuration or local absolute build paths.

## What it covers

- Full offline bootstrap of the official DSH app and Desktop from a pinned portable kernel.
- Minimal kernel patch for portable home/DSH/workspace roots and bundled-toolchain resolution.
- Bundled PowerShell 7, Git/GNU Bash, Python virtual environment and .NET SDK.
- Relocatable Python entry points and pnpm command shims.
- pnpm link materialization for exFAT/U drives.
- Optional C# WinForms launcher with a custom icon workflow.
- Verification, secret/privacy audit, cleanup and rollback checklists.

## Requirements

- Windows 10 22H2 or Windows 11 x64 for the resulting bundle.
- A networked build machine with PowerShell 5.1 or later and Git for patch application.
- About 5 GB free during build; the finished bundle is roughly 4 GB plus user data.
- Use a short destination root such as `E:\DSH-Portable`.

The launcher template targets the .NET Framework 4.8 included with Windows 10 22H2 and Windows 11. DSH itself uses its bundled Node runtime. Keep a `.cmd` fallback for systems where .NET Framework is disabled.

## Quick start

1. Read `SKILL.md`, `references/build-playbook.md` and the patch README before executing anything.
2. Obtain a **pristine** upstream kernel at `v0.4.3`, record its archive SHA-256, and inspect its bootstrap and lifecycle scripts.
3. Add the verified official PowerShell 7 runtime under `runtime/powershell` first. The patched preflight intentionally refuses to run without it; create the `powershell.exe` entry expected by batch launchers when only `pwsh.exe` is shipped.
4. Preview and apply the source overlay from this repository:

   ```powershell
   pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root>
   pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root> -Apply
   ```

   The installer checks that all five patched files still match the pinned upstream hashes, prechecks both the kernel and DSH 0.4.0 verifier patches, defaults to a dry run, and keeps recoverable originals in a sibling backup directory. It also installs the text-only runtime patch tools under `tools/`. See `patches/dsh-0.4.0/README.md` for the verified DSH/Desktop `0.4.0-rc.1` and dshmarket `1.89.1` adaptation.

5. Bootstrap the official Node/pnpm/DSH/Desktop layers on the build machine, then add MinGit/Bash, Python and the .NET SDK from official verified artifacts. Never rely on host PATH ordering.
6. Materialize pnpm links:

   ```powershell
   pwsh -File scripts/Materialize-ReparsePoints.ps1 `
     -Source <built-tree> -Destination <release-tree> `
     -RelativeRoots home/profiles
   ```

7. Materialize relative pnpm shims and remove build paths as described in the playbook.
8. Verify the release:

   ```powershell
   pwsh -File scripts/Test-PortableBundle.ps1 `
     -Root <release-tree> -BuildPath <build-tree>
   ```

9. Optionally build the C# launcher:

   ```powershell
   pwsh -File scripts/New-LauncherIcon.ps1 `
     -ApplicationExe <desktop-exe> -OutputIco <launcher.ico>
   pwsh -File scripts/Build-Launcher.ps1 `
     -OutputDirectory <release-root> -IconFile <launcher.ico>
   ```

10. Run upstream `doctor`, the shell verification tools, the isolated runtime validation, Web and Desktop smoke tests, and a relocated-path test.

After the complete payload exists, `clean-ship refresh` recalculates the local shell manifest and `version.json`. If `tools/` contains user-built utilities, preserve their manifest entries before refresh and restore them afterwards; otherwise a later shell upgrade may treat those tools as stale shell files.

## Repository layout

```text
SKILL.md
README.md
NOTICE.md
LICENSE
patches/
  kernel-v0.4.3/
    portable-enhancements.patch
    README.md
    LICENSE.upstream
  dsh-0.4.0/
    verify-shell-1.89.1.patch
    README.md
    LICENSE.deepseek-harness.txt
    LICENSE.dshmarket.txt
overlay/
  README.md
  portable-tools/       # text source copied into the kernel build
  portable-config/      # pip/NuGet config, Python lock, sanitized manifest example
  tools/                # DSH runtime patches, shared-plugin logic and self-tests
references/
  build-playbook.md
  acceptance-matrix.md
  security-and-licensing.md
  versions-example.json
scripts/
  Install-PortableOverlay.ps1
  Test-SourceTree.ps1
  Test-PortableBundle.ps1
  Materialize-ReparsePoints.ps1
  New-LauncherIcon.ps1
  Build-Launcher.ps1
assets/
  Launcher.cs
```

## Safety checks

Before publishing or packaging source changes:

```powershell
pwsh -File scripts/Test-SourceTree.ps1
git diff --check
git status --short
```

`Test-SourceTree.ps1` rejects dependency/application directories, executable and archive payloads, secret-like files, common token/private-key patterns, local user/build paths and oversized binaries. It reports only rule names and paths, never the suspected secret text. Scanner success is not a substitute for human review of the staged diff.

## Verification limits

Passing these checks on a build machine does not prove:

- behavior on a second clean Windows installation;
- behavior on a real exFAT/FAT32 U drive;
- login, model calls or online plugin installation;
- absence of every possible Windows/Electron/browser cache write.

Record these as explicit remaining tests rather than claiming them.

## License and trademarks

Original code and documentation are MIT licensed. The kernel patch contains MIT-licensed portions of `Blue-Seventeen/DSH-Portable-Kernel`; attribution and the upstream license are in `NOTICE.md` and `patches/kernel-v0.4.3/`. DeepSeek Harness, Node.js, PowerShell, Git for Windows, Python and .NET remain under their respective upstream licenses. This project is not affiliated with DeepSeek. Do not redistribute an official application icon or binary unless its license permits it; `New-LauncherIcon.ps1` is a local build helper, not a bundled asset.
