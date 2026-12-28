# Notices and upstream attribution

Original documentation, patch assembly, portable-tool source and scripts in this repository are MIT licensed under the root `LICENSE`.

## DSH-Portable-Kernel

`patches/kernel-v0.4.3/portable-enhancements.patch` contains modified portions of [Blue-Seventeen/DSH-Portable-Kernel](https://github.com/Blue-Seventeen/DSH-Portable-Kernel) at tag `v0.4.3`, commit `38c0b12320a0d6287a32462647c7ef8490ca0986`. That project is MIT licensed; its license text is preserved at `patches/kernel-v0.4.3/LICENSE.upstream`.

## DSH runtime adaptation

`patches/dsh-0.4.0/verify-shell-1.89.1.patch` and the runtime tools under `overlay/tools/` contain short source anchors and modified integration logic for the MIT-licensed [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) and [dshmarket](https://github.com/dsh-market/dsh-market). Their license texts are preserved at `patches/dsh-0.4.0/LICENSE.deepseek-harness.txt` and `patches/dsh-0.4.0/LICENSE.dshmarket.txt`. No application bundle, npm dependency tree or compiled payload is included.

## Third-party applications and runtimes

This repository does not redistribute DeepSeek Harness, the DeepSeek or Electron application bundles, Node.js, pnpm, PowerShell, Git for Windows, Python, .NET or any NuGet/npm package. Builders obtain those artifacts from official sources and remain responsible for their licenses, checksums, signatures and terms.

DeepSeek and DeepSeek Harness are names of their respective owner. This project is an interoperability and packaging method, not an official DeepSeek product, and is not affiliated with or endorsed by DeepSeek.
