#!/usr/bin/env bash

main() (
  set -euo pipefail

  usage() {
    cat <<'EOF'
Install Scriptopotamus (scrippo) and Bloat (bloat) from source.

Usage:
  install.sh [options]

Options:
  --skills        Install AI agent skills without prompting
  --no-skills     Skip AI agent skills without prompting
  --nvim          Install the Neovim extension without prompting
  --no-nvim       Skip the Neovim extension without prompting
  --vscode        Install the VS Code extension without prompting
  --no-vscode     Skip the VS Code extension without prompting
  --bat           Install bat syntax highlighting without prompting
  --no-bat        Skip bat syntax highlighting without prompting
  --all           Install all optional components without prompting
  --no-optional   Skip all optional components without prompting
  -h, --help      Show this help text

Environment variables:
  INSTALL_DIR     Destination directory for binaries (default: ~/.local/bin)
  SKILL_DIRS      Space-separated directories to link skills into
  NVIM_PACK_DIR   Neovim package directory for scrippo.nvim
  BAT_SYNTAX_DIR  bat syntaxes directory for Scriptopotamus.sublime-syntax
  INSTALL_SKILLS  Set to 1 or 0 to install/skip skills without prompting
  INSTALL_NVIM    Set to 1 or 0 to install/skip the Neovim extension
  INSTALL_VSCODE  Set to 1 or 0 to install/skip the VS Code extension
  INSTALL_BAT     Set to 1 or 0 to install/skip bat syntax highlighting
EOF
  }

  install_skills_opt=${INSTALL_SKILLS:-}
  install_nvim_opt=${INSTALL_NVIM:-}
  install_vscode_opt=${INSTALL_VSCODE:-}
  install_bat_opt=${INSTALL_BAT:-}

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --skills) install_skills_opt=1 ;;
      --no-skills) install_skills_opt=0 ;;
      --nvim) install_nvim_opt=1 ;;
      --no-nvim) install_nvim_opt=0 ;;
      --vscode) install_vscode_opt=1 ;;
      --no-vscode) install_vscode_opt=0 ;;
      --bat) install_bat_opt=1 ;;
      --no-bat) install_bat_opt=0 ;;
      --all)
        install_skills_opt=1
        install_nvim_opt=1
        install_vscode_opt=1
        install_bat_opt=1
        ;;
      --no-optional)
        install_skills_opt=0
        install_nvim_opt=0
        install_vscode_opt=0
        install_bat_opt=0
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        printf 'Unknown option: %s\n' "$1" >&2
        usage >&2
        exit 1
        ;;
    esac
    shift
  done

  for tool in git make cargo; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      printf 'Installing Scriptopotamus and Bloat requires %s.\n' "$tool" >&2
      exit 1
    fi
  done

  bin_dir=${INSTALL_DIR:-"$HOME/.local/bin"}
  for name in scrippo scrippo-core scriptopotamus bloat bloat-core; do
    if [[ -d "$bin_dir/$name" ]]; then
      printf 'Cannot replace directory %s/%s\n' "$bin_dir" "$name" >&2
      exit 1
    fi
  done

  work_dir=$(mktemp -d "${TMPDIR:-/tmp}/scrippo-install.XXXXXXXX")
  trap 'rm -rf -- "$work_dir"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  scriptopotamus_repo=${SCRIPPO_REPO_URL:-https://github.com/michaelmunson/scriptopotamus.git}
  bloat_repo=${BLOAT_REPO_URL:-https://github.com/michaelmunson/bloat.git}
  scriptopotamus_branch=${SCRIPPO_BRANCH:-main}
  bloat_branch=${BLOAT_BRANCH:-main}

  # Cargo resolves Bloat's Scriptopotamus dependency from the sibling checkout.
  git clone --depth 1 --branch "$scriptopotamus_branch" "$scriptopotamus_repo" "$work_dir/scriptopotamus" </dev/null
  git clone --depth 1 --branch "$bloat_branch" "$bloat_repo" "$work_dir/bloat" </dev/null

  CARGO_TARGET_DIR=target make -C "$work_dir/scriptopotamus" build-release </dev/null
  PATH="$work_dir/scriptopotamus/target/release:$PATH" CARGO_TARGET_DIR=target \
    make -C "$work_dir/bloat" build-release SCRIPPO_CORE=scrippo-core </dev/null

  mkdir -p -- "$bin_dir"
  bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd)

  scrippo_release="$work_dir/scriptopotamus/target/release"
  bloat_release="$work_dir/bloat/target/release"

  install -m 755 -- "$scrippo_release/scrippo" "$scrippo_release/scrippo-core" "$bin_dir/"
  ln -sfn -- scrippo "$bin_dir/scriptopotamus"
  install -m 755 -- "$bloat_release/bloat" "$bloat_release/bloat-core" "$bin_dir/"

  printf 'Installed scrippo, scrippo-core, scriptopotamus, bloat, and bloat-core in %s\n' "$bin_dir"
  if [[ :$PATH: != *":$bin_dir:"* ]]; then
    printf 'Add this directory to PATH with: export PATH=%q:"$PATH"\n' "$bin_dir"
  fi

  has_tty=0
  if ( exec </dev/tty >/dev/tty ) 2>/dev/null; then
    has_tty=1
  fi
  warned_no_tty=0

  prompt_yes_no() {
    local prompt=$1
    local reply=""
    while true; do
      printf '%s [y/N] ' "$prompt" >/dev/tty
      if ! IFS= read -r reply </dev/tty; then
        return 1
      fi
      case "$reply" in
        [yY]|[yY][eE][sS]) return 0 ;;
        ""|[nN]|[nN][oO]) return 1 ;;
        *) printf 'Please answer y or n.\n' >/dev/tty ;;
      esac
    done
  }

  should_install() {
    local flag=$1
    local prompt=$2
    case "$flag" in
      1|y|Y|yes|YES|true|TRUE) return 0 ;;
      0|n|N|no|NO|false|FALSE) return 1 ;;
      "")
        if [[ $has_tty -eq 1 ]]; then
          prompt_yes_no "$prompt"
          return $?
        fi
        if [[ $warned_no_tty -eq 0 ]]; then
          printf 'Non-interactive shell detected; skipping optional prompts. Re-run with --skills, --nvim, --vscode, --bat, or --all to install them.\n'
          warned_no_tty=1
        fi
        return 1
        ;;
      *)
        printf 'Invalid option value %q for prompt %q; expected 1 or 0.\n' "$flag" "$prompt" >&2
        return 1
        ;;
    esac
  }

  install_skills() {
    local source_dir=$1
    local data_dir="${XDG_DATA_HOME:-"$HOME/.local/share"}/scriptopotamus"
    local skills_store="$data_dir/skills"
    local skill_dirs=()

    if [[ -n ${SKILL_DIRS:-} ]]; then
      read -r -a skill_dirs <<< "$SKILL_DIRS"
    else
      skill_dirs=(
        "$HOME/.claude/skills"
        "$HOME/.codex/skills"
        "$HOME/.cursor/skills"
        "$HOME/.agents/skills"
      )
    fi

    if [[ ${#skill_dirs[@]} -eq 0 ]]; then
      return 0
    fi

    mkdir -p -- "$skills_store"
    local skill name dest dir
    for skill in "$source_dir"/dev/skills/*/; do
      [[ -d "$skill" ]] || continue
      name=$(basename -- "$skill")
      dest="$skills_store/$name"
      rm -rf -- "$dest"
      cp -R -- "${skill%/}" "$dest"

      for dir in "${skill_dirs[@]}"; do
        mkdir -p -- "$dir"
        if [[ -e "$dir/$name" && ! -L "$dir/$name" ]]; then
          printf 'Skipping %s/%s: exists and is not a symlink (remove it and re-run)\n' "$dir" "$name" >&2
          continue
        fi
        ln -sfn -- "$dest" "$dir/$name"
        printf 'Installed skill: %s/%s -> %s\n' "$dir" "$name" "$dest"
      done
    done
  }

  install_nvim() {
    local source_dir=$1
    local nvim_pack_dir="${NVIM_PACK_DIR:-"${XDG_DATA_HOME:-"$HOME/.local/share"}/nvim/site/pack/scriptopotamus/start"}"
    local nvim_dest="$nvim_pack_dir/scrippo.nvim"

    mkdir -p -- "$nvim_pack_dir"
    rm -rf -- "$nvim_dest"
    cp -R -- "$source_dir/dev/nvim" "$nvim_dest"
    printf 'Installed Neovim extension in %s\n' "$nvim_dest"
  }

  install_vscode() {
    local source_dir=$1
    local data_dir="${XDG_DATA_HOME:-"$HOME/.local/share"}/scriptopotamus"

    if ! command -v npm >/dev/null 2>&1 || ! command -v npx >/dev/null 2>&1; then
      printf 'Skipping VS Code extension: npm and npx are required to build the .vsix package.\n' >&2
      return 1
    fi

    printf 'Building VS Code extension...\n'
    if ! make -C "$source_dir" build-extension </dev/null; then
      printf 'Failed to build VS Code extension.\n' >&2
      return 1
    fi

    local vsix="$source_dir/dev/vscode-ext/scriptopotamus.vsix"
    if [[ ! -f "$vsix" ]]; then
      printf 'Failed to locate built VS Code extension at %s.\n' "$vsix" >&2
      return 1
    fi

    local installed=0
    local cli
    for cli in code cursor code-insiders codium; do
      if command -v "$cli" >/dev/null 2>&1; then
        if "$cli" --install-extension "$vsix" --force </dev/null; then
          printf 'Installed VS Code extension via %s\n' "$cli"
          installed=1
        else
          printf 'Failed to install VS Code extension via %s\n' "$cli" >&2
        fi
      fi
    done

    if [[ $installed -eq 0 ]]; then
      mkdir -p -- "$data_dir"
      cp -- "$vsix" "$data_dir/scriptopotamus.vsix"
      printf 'No VS Code CLI (code, cursor, code-insiders, codium) found in PATH.\n'
      printf 'Saved extension package to %s/scriptopotamus.vsix\n' "$data_dir"
      printf 'Install it manually from your editor via "Extensions: Install from VSIX...".\n'
    fi
  }

  install_bat() {
    local source_dir=$1
    local bat_bin=""
    if command -v bat >/dev/null 2>&1; then
      bat_bin=bat
    elif command -v batcat >/dev/null 2>&1; then
      bat_bin=batcat
    else
      printf 'Skipping bat syntax highlighting: bat is not installed.\n' >&2
      return 1
    fi

    local syntax_dir="${BAT_SYNTAX_DIR:-"$("$bat_bin" --config-dir)/syntaxes"}"
    local syntax_dest="$syntax_dir/Scriptopotamus.sublime-syntax"

    mkdir -p -- "$syntax_dir"
    cp -- "$source_dir/dev/bat/syntaxes/Scriptopotamus.sublime-syntax" "$syntax_dest"
    "$bat_bin" cache --build </dev/null
    printf 'Installed bat syntax highlighting in %s\n' "$syntax_dest"
  }

  printf '\n'
  if should_install "$install_skills_opt" "Install Scriptopotamus skills (Claude, Codex, Cursor, Agents)?"; then
    install_skills "$work_dir/scriptopotamus" || true
  fi

  if should_install "$install_nvim_opt" "Install the Neovim extension (scrippo.nvim)?"; then
    install_nvim "$work_dir/scriptopotamus" || true
  fi

  if should_install "$install_vscode_opt" "Install the VS Code extension?"; then
    install_vscode "$work_dir/scriptopotamus" || true
  fi

  if should_install "$install_bat_opt" "Install bat syntax highlighting?"; then
    install_bat "$work_dir/scriptopotamus" || true
  fi
)

main "$@"
