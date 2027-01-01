# About this fork

This is a modified version of [Sunbird](https://github.com/sunbird-tools/sunbird), forked on 2027-01-01 at commit `71b30a98` (after v0.9.0). It stays under the EUPL-1.2, like Sunbird (see [LICENSE](../LICENSE)). The git history after that commit lists every change and its date. This fork is not affiliated with the Sunbird project, so report its bugs here and not to Sunbird.

**Do not install builds of this fork yet.** The launcher and the in-app updater still fetch from `assets.sunbird.tools` and Sunbird's releases (`crates/inject/src/main.rs`, `crates/runtime/src/update.rs`), so an installed build would replace itself with Sunbird's.

## Staying close to upstream

Discord changes its binary often, and Sunbird's locators are what keeps up with it. Every local edit there makes the next merge harder.

- `crates/hook`, `crates/sigs` and `crates/sigscan` stay as upstream has them. Send a fix for them upstream first (Sunbird takes changes through Gerrit, see [CONTRIBUTING.md](../CONTRIBUTING.md)), and carry it here only while it waits there.
- Put new features in crates of their own, and keep the edits that connect them to upstream's files small.
- Merge upstream, never rebase onto it, so published history stays as it is.

```sh
git remote add upstream https://github.com/sunbird-tools/sunbird
git remote set-url --push upstream DISABLED
git fetch upstream
git merge upstream/main
```

This prints what the fork changed in the three crates, and should print nothing or only fixes that wait upstream:

```sh
git diff --stat upstream/main...HEAD -- crates/hook crates/sigs crates/sigscan
```

## Building on Windows

Requirements:

- Rust's `x86_64-pc-windows-msvc` toolchain, at the version `RUSTUP_TOOLCHAIN` names in [ci.yml](../.github/workflows/ci.yml).
- Visual Studio Build Tools with the C++ workload and a Windows SDK.
- `clang-cl`, from either the Visual Studio component "C++ Clang Compiler for Windows" or `winget install LLVM.LLVM`. `sunhook-sys` calls it by name, since MSVC's `cl` cannot assemble ShadowHook's `.S` files.

```powershell
.\scripts\setup-windows.ps1; cargo build --release -p phoenix-loader -p phoenix-inject
```

The setup script puts `clang-cl` on `PATH` for the session. It also repairs `sunhook-sys/shadowhook`, a git symlink that Cargo writes as a text file unless `core.symlinks` is on, which makes the build fail with missing C sources. Run it once per session, and again after `Cargo.lock` moves `sunhook-sys`.

Linux needs `clang`, and macOS needs Xcode's command line tools. Plain `cargo build --release -p phoenix-loader` works on both.

## CI

[ci.yml](../.github/workflows/ci.yml) runs clippy with warnings denied, a build and the tests on Linux, Windows and macOS, plus `cargo audit` on both lockfiles. It does not cover what upstream's circus also checks: Android and iOS builds, the locators on pinned Discord builds, the plugins, and the live tests on a real client.

`deploy-site.yml` and `discord.yml` publish Sunbird's site and upload to its Gerrit. They are disabled in this repository's Actions settings and left in the tree so merges stay clean.
