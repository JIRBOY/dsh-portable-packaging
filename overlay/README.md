# Portable source overlay

This directory contains only original text source files that complete the pinned kernel patch. The installer copies them into a kernel root after applying `patches/kernel-v0.4.3/portable-enhancements.patch`.

- `portable-tools/` — relocation, validation, Python repair and command-entry helpers for the portable child environment.
- `portable-config/` — pip/NuGet configuration, the tested Python package lock, and a sanitized build-manifest example.

No compiled executable, dependency tree, application bundle, credential, user skill or runtime cache belongs here. `venv-launchers/*.exe` from the local build are intentionally excluded: the Python repair script recreates recoverable command wrappers from `entry_points.txt` when the bundle starts.

Before distribution, run `scripts/Test-SourceTree.ps1`, then apply the overlay to a fresh upstream tree and repeat the build checks in `references/acceptance-matrix.md`.
