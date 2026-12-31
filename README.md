# scrippo

Umbrella repository for the [Scriptopotamus](https://michaelmunson.github.io/scriptopotamus/) ecosystem, combining the compiler, package manager, and default package registry as Git submodules.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/michaelmunson/scrippo/main/install.sh | bash
```

The installer builds from source and installs `scrippo`, `scrippo-core`, `scriptopotamus`, `bloat`, and `bloat-core` into `~/.local/bin` by default. It requires Git, Make, and a Rust toolchain with a native linker. Set `INSTALL_DIR` to install into a different directory.

After installing `scrippo` and `bloat`, the installer prompts whether you also want to install:

- **Skills** — AI agent skills for writing Scriptopotamus (`~/.claude/skills`, `~/.codex/skills`, `~/.cursor/skills`, and `~/.agents/skills`)
- **Neovim extension** — syntax highlighting, indentation, and context-aware completion (`~/.local/share/nvim/site/pack/scriptopotamus/start/scrippo.nvim`)
- **VS Code extension** — syntax highlighting, completion, linting, and compiler diagnostics (packaged via `npm`/`npx` and installed for detected `code`, `cursor`, `code-insiders`, or `codium` CLIs)
- **bat syntax highlighting** — Sublime syntax definition installed into `$(bat --config-dir)/syntaxes` and compiled into `bat`'s cache

For non-interactive installs, pass flags to `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/michaelmunson/scrippo/main/install.sh | bash -s -- --all
# or pick individually: --skills, --nvim, --vscode, --bat, --no-optional
```

## Submodules

### [`scriptopotamus`](./scriptopotamus)

[github.com/michaelmunson/scriptopotamus](https://github.com/michaelmunson/scriptopotamus) · [Documentation](https://michaelmunson.github.io/scriptopotamus/)

The Scriptopotamus (`scrippo`) language and compiler. Scriptopotamus is a language for shell programs that compiles to Bash, adding typed variables, indentation-scoped blocks, functions, imports, macros, and command trees with generated usage text and tab completion.

Also contains editor and terminal tooling (`dev/nvim`, `dev/vscode-ext`, `dev/bat`), AI agent skills (`dev/skills`), standard library modules (`stdlib/`), and the documentation site (`docs/`).

### [`bloat`](./bloat)

[github.com/michaelmunson/bloat](https://github.com/michaelmunson/bloat)

The package manager for `.scrippo` files. `bloat` manages both project-local (`.scrippo/lib`) and global (`~/.scrippo/lib`) scripts and libraries: creating (`bloat new`), editing (`bloat edit`), deleting (`bloat delete`), and installing, updating, inspecting, listing, and removing shared packages from a registry, Git repository, or local directory.

### [`bloat-registry`](./bloat-registry)

[github.com/michaelmunson/bloat-registry](https://github.com/michaelmunson/bloat-registry)

The default package registry searched by `bloat install <name>` for bare package names. It hosts shared `.scrippo` packages declaring `@info` metadata, including:

- `shell` — editable command input queued for the calling interactive shell
- `llm` — query LLM providers (`codex`, `claude`, `agy`, `fireworks`, `ollama`) via `--model provider/model`
- `shellm` — turn natural-language requests into shell commands queued on the command line, with a local Ollama model by default
- `push` — interactively stage, commit (optionally with AI-generated commit messages), and push Git changes
- `copy` — copy arguments to the macOS clipboard
- `tropolab` — TropoLab forecasts, outlooks, and weather alerts

## Cloning with submodules

```bash
git clone --recurse-submodules https://github.com/michaelmunson/scrippo.git
```

If you already cloned without `--recurse-submodules`:

```bash
git submodule update --init --recursive
```
