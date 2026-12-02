#!/bin/sh
# Installs oc-* OpenCode plugins: clones (or updates) each repo next to this script and runs its installer.
#   ./install.sh                       # asks which plugins to install
#   ./install.sh machine github azure  # installs these (names with or without the oc- prefix)
#   ./install.sh all
# Needs only Pixi (https://pixi.sh): git comes from conda-forge through `pixi exec`. Re-run any time to update.
set -eu

ALL="machine github huggingface atlassian rhythms runpod migadu azure m365 google claude enhance knowhow pixi kakoune"
BASE="${OC_PLUGINS_BASE:-https://github.com/p-w-rs}"
case "$0" in */*) DIR="${0%/*}" ;; *) DIR=. ;; esac
DIR="$(cd "$DIR" && pwd)"
WHERE="${OC_PLUGINS_DIR:-${DIR%/*}}"
WHERE="${WHERE:-/}"

describe() {
  case "$1" in
    machine) echo "SSH machines, sudo and env vars for agents" ;;
    github) echo "GitHub accounts for git and gh, per-account permissions" ;;
    huggingface) echo "Hugging Face models, datasets, Spaces; the token for hf, git and Python" ;;
    atlassian) echo "Jira and Confluence" ;;
    rhythms) echo "Rhythms OKRs, check-ins and documents" ;;
    runpod) echo "RunPod pods, serverless, storage, SSH into pods" ;;
    migadu) echo "Migadu email: domains, mailboxes, aliases, forwardings; audits" ;;
    azure) echo "Azure via the Azure CLI, SSH into VMs" ;;
    m365) echo "Outlook mail and calendar, Teams, OneDrive, SharePoint" ;;
    google) echo "Google Drive, Docs, Sheets and Slides (personal Google account)" ;;
    claude) echo "Claude models in OpenCode with your own Claude sign-in" ;;
    enhance) echo "Task notes with Pause/Resume, reminders, top-of-mind cues, Word/Excel/PowerPoint/PDF, project search, shared terminals" ;;
    pixi) echo "Agents use Pixi for scripts and projects in any language; hints; bundled Pixi docs" ;;
    knowhow) echo "Expert know-how: data science, figures, ML, Odin, Zenoh/ROS 2/MCAP, C libraries; a private reference library with citations" ;;
    kakoune) echo "Agents in Kakoune (with kakophony): see your selection, read unsaved buffers, edit through Kakoune's undo" ;;
  esac
}

command -v pixi >/dev/null 2>&1 || { echo "Missing pixi. Install it first: curl -fsSL https://pixi.sh/install.sh | sh" >&2; exit 1; }
# git from conda-forge, cached by Pixi after the first use; the computer's own git (if any) is not needed.
git() { pixi exec --spec "git=2.*" -- git "$@"; }

if [ "$#" -eq 0 ]; then
  echo "Which plugins? (space-separated names, or 'all')"
  for name in $ALL; do printf '  %-10s %s\n' "$name" "$(describe "$name")"; done
  printf '> '
  read -r answer
  set -- $answer
fi
[ "${1:-}" = all ] && set -- $ALL
[ "$#" -gt 0 ] || { echo "Nothing selected." >&2; exit 1; }

failed=""
for item in "$@"; do
  name="${item#oc-}"
  case " $ALL " in *" $name "*) ;; *) echo "Unknown plugin: $item (choose from: $ALL)" >&2; failed="$failed $name"; continue ;; esac
  repo="$WHERE/oc-$name"
  echo
  echo "== oc-$name: $(describe "$name")"
  if [ -d "$repo/.git" ]; then git -C "$repo" pull --ff-only -q
  else git clone -q "$BASE/oc-$name.git" "$repo"
  fi
  if (cd "$repo" && pixi run --locked install); then :; else failed="$failed $name"; fi
done

echo
if [ -n "$failed" ]; then echo "Failed:$failed (see the output above)"; exit 1; fi
echo "Done. OpenCode picks up the changes by itself (or use /reload); then open Settings to add accounts, or ask your agent to set them up."
