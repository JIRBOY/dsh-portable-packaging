# Build Playbook

This playbook describes the portable source in this repository. Use placeholders such as `<kernel-root>`, `<build-root>` and `<portable-root>`; never publish a bundle containing your own absolute paths or personal data.

## 1. Freeze the inputs

1. Choose the published kernel tag `v0.4.3` at commit `38c0b12320a0d6287a32462647c7ef8490ca0986`. Record the archive URL and SHA-256 (`06d3a72e...e744e` for the verified source archive).
2. Inspect the archive, bootstrap, environment, launcher, download and lifecycle scripts before executing them. An unsigned Git tag must be recorded as unsigned.
3. Read `patches/kernel-v0.4.3/README.md`. The patch is deliberately pinned and should not be forced onto another shell version.
4. Pin Node.js, pnpm, PowerShell, MinGit, Python and .NET to official artifacts. Record URL, version, size and SHA-256/SHA-512 or Authenticode result.
5. Decide the DSH app and Desktop versions. The patched bootstrap installs the exact `dshVersion` in `version.json`; update that snapshot deliberately instead of accepting a moving `latest` during bootstrap.

`references/versions-example.json` records one verified version set. It is evidence of a past build, not a future compatibility promise.

## 2. Stage the kernel and portable source

1. Extract or clone the pristine kernel into a new empty staging tree. Keep source archives and downloads outside the final bundle.
2. Add the verified official PowerShell 7 ZIP under `runtime/powershell`. Batch launchers invoke the name `powershell`, so provide that entry alongside `pwsh.exe` if the distribution only ships `pwsh.exe`. Do this before invoking the patched preflight.
3. Preview the overlay:

   ```powershell
   pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root>
   ```

4. Confirm every listed file is expected, then apply it:

   ```powershell
   pwsh -File scripts/Install-PortableOverlay.ps1 -KernelRoot <kernel-root> -Apply
   ```

The installer verifies the original SHA-256 of all five patched files against the upstream manifest. It refuses a modified or different-version tree, non-text overlay payloads and a backup inside the kernel tree. It writes a recoverable backup beside the tree.

The patch provides:

- child-only `HOME`, `APPDATA`, `LOCALAPPDATA`, XDG, DSH, cache, temporary and staging roots under the portable root;
- a PATH containing bundled PowerShell, Git/Bash, Python, .NET, Node and pnpm;
- `DSH_PORTABLE_WORKSPACE_ROOT`, bound by `home/cordis.patch.yml` to the workspace controller;
- bundled-PowerShell use in preflight and filesystem detection;
- launch-time update checks disabled by default while leaving explicit update commands available;
- bootstrap pinned to `version.json`;
- product analytics disabled in the generic profile patch.

Do not override `USERPROFILE`. Windows input methods and system components may write personal dictionaries or statistics through it.

## 3. Bootstrap official layers

Run the bootstrap on the networked build machine after the PowerShell runtime is present:

```bat
dsh-portable.cmd bootstrap
```

It must produce:

- `runtime/node/bin/node.exe`
- `runtime/pnpm/dist/pnpm.mjs`
- `app/node_modules/@deepseek-ai/dsh/lib/bin.js`
- `desktop/resources/app.asar`
- shared profile dependencies under `home/profiles/node_modules`

Verify the app's nested `package.json` version and the Desktop `app.asar` version. Record the downloaded installer size and SHA-512 actually verified. Never rely on a filename alone.

A target machine must start with all four layers present without executing bootstrap or downloading a package.

## 4. Add the remaining portable toolchain

- **MinGit**: extract an official release, test `git.exe`, and expose Bash correctly. If the archive names it only `sh.exe`, create and smoke-test `bash.exe`; set `MSYS2_PATH_TYPE=inherit`.
- **Python**: extract the official x64 runtime, create a relocatable venv, install the locked packages, and keep pip cache/config inside the root. `portable-tools/repair_python.py` rewrites `pyvenv.cfg`, activation scripts and absolute-path console launchers at every start.
- **.NET SDK**: extract the official SDK, set `DOTNET_ROOT`, `DOTNET_CLI_HOME`, NuGet package/HTTP/plugin caches and telemetry opt-out through the patched `env.cmd`. Test an actual `dotnet new`, build and run.
- **PowerShell**: keep both `pwsh.exe` and the compatible `powershell.exe` entry used by batch scripts.
- **VC runtime**: include only files whose redistribution terms permit it, or test a clean target that already has the supported VC runtime.

Do not depend on host PATH ordering. Every resolved executable must be inside the portable root.

## 5. Skills and workspace

- Copy only reviewed skills. Exclude `.git`, `node_modules`, virtual environments, caches, credentials, browser data and private notes.
- Validate top-level `<name>/SKILL.md`, lowercase kebab-case names, YAML frontmatter and non-empty descriptions with `portable-tools/validate-skills.py`.
- Keep incompatible originals unchanged and report skipped names instead of silently renaming them.
- Start once with no existing profile/storage state and confirm the default workspace resolves under the portable root, not host Documents.

## 6. Normalize links and shims for exFAT

1. Enumerate reparse points in the complete tree.
2. Materialize pnpm directory links with `scripts/Materialize-ReparsePoints.ps1`, or rebuild with a copy-only layout.
3. Confirm zero reparse points before copying to exFAT/FAT32.
4. Rewrite pnpm `.bin` CMD, PS1 and POSIX sh shims with relative `%~dp0`, `$basedir` or `$PSScriptRoot` resolution.
5. Remove `.bak` files and stale app pnpm metadata containing build paths.
6. Run `pnpm list --depth 0` and execute at least one relative shim such as `js-yaml --help`.

## 7. Optional C# launcher

`assets/Launcher.cs` is a WinForms WinExe that resolves either the portable root or a project root containing `release/DSH-Portable`. It starts Desktop through a hidden Shell process and observes the window/process instead of waiting on a redirected stdout pipe. Web, preflight and validation open in a separate console.

Build it with `scripts/Build-Launcher.ps1` and generate an icon locally with `scripts/New-LauncherIcon.ps1`. The template targets Windows' built-in .NET Framework 4.8 and needs no SDK on the target. Keep the `.cmd` fallback. Do not commit the extracted official icon or compiled launcher.

## 8. Refresh the local shell manifest

After the full payload exists, `clean-ship refresh` recalculates the shell-file hashes in `shell-version.json` and the physical counts in `version.json`.

If `tools/` contains user-built utilities that are not part of the upstream shell whitelist:

1. Back up the local shell-file list before refresh.
2. Run refresh.
3. Restore the pre-refresh entries for user tools.
4. Confirm the shell updater will not later classify them as stale shell files and delete them.

This step makes local verification honest; it does not turn a modified shell into an upstream release. Record local drift separately.

## 9. Clean and release

- Remove or move test credentials, sessions, browser/shell profiles, crash logs, `.bak` files and generated compile caches.
- Do not run a destructive cleaner against a drive that contains real user data merely to make a generic checker pass. Preserve user data or use a fresh release build.
- Run `scripts/Test-PortableBundle.ps1 -Root <portable-root> -BuildPath <build-root>`.
- Run `scripts/Test-SourceTree.ps1` before publishing the source overlay itself.
- Run upstream `doctor`, the version-appropriate shell verification and isolated runtime validation.
- Start Web under a PATH containing only System32; verify an HTTP response and page title.
- Start Desktop; verify the process and a real main window, then close the test instance.
- Copy to a Chinese/space path and a different mapped drive; repeat isolated toolchain, Web and workspace checks.
- Record what was not tested: a second clean PC, a physical exFAT drive, login, model calls and online plugin installation.
