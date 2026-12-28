# Agent instructions

## Issue tracking

All issues for the Scriptopotamus ecosystem (`scrippo`, `scriptopotamus`, `bloat`, and `bloat-registry`) are tracked on GitHub in the umbrella repository **`michaelmunson/scrippo`**.

- Always create, list, search, and update issues in `michaelmunson/scrippo` (for example with `gh issue create -R michaelmunson/scrippo ...`).
- Do not create issues in the individual submodule repositories (`scriptopotamus`, `bloat`, `bloat-registry`) or in external trackers unless explicitly asked.

## Submodules

- When making changes inside `scriptopotamus/`, follow [`scriptopotamus/AGENTS.md`](./scriptopotamus/AGENTS.md) (updating docs, skills, Neovim support, and VS Code extension together).
- Use `_ master-pull` and `_ master-push` from [`_.scrippo`](./_.scrippo) to keep submodules and the umbrella repository synced on `main`.

## Versioning

Always bump versions whenever changing code:

- **`scriptopotamus`**: bump `version` in `scriptopotamus/Cargo.toml`, `scriptopotamus/Cargo.lock`, and `scriptopotamus/dev/vscode-ext/package.json` (and create/push git tag `vX.Y.Z`).
- **`bloat`**: bump `version` in `bloat/Cargo.toml` and `bloat/Cargo.lock` (and create/push git tag `vX.Y.Z`).
- **`bloat-registry`**: bump `@info --version` on any modified registry package so `bloat update` picks up the change.
- Use semver (`patch` for bug fixes, `minor` for new features, `major` for breaking changes).
