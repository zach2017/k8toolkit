#!/bin/bash
# cleanup_space.sh - macOS space cleanup review tool
# Generates a report of large directories and non-critical files/caches for review.
# Never deletes anything. With --rm it only prints the rm command.
#
# Usage:
#   ./cleanup_space.sh                  # Generate report file
#   ./cleanup_space.sh --rm /path/to/item   # Print rm command only (does not execute)
#   ./cleanup_space.sh --help

set -euo pipefail

REPORT_PREFIX="cleanup_space_report"
MIN_FILE_SIZE="+100M"          # files larger than this
TOP_DIRS=25                    # how many largest home subdirs to show
TOP_LARGE_FILES=40             # how many large files to list

usage() {
    cat <<EOF
macOS Cleanup Space Tool

Generates a reviewable report of large directories and common non-critical
locations (caches, logs, Downloads, etc.). Never deletes anything.

Usage:
  $0
      Scan and write a timestamped report file in the current directory.

  $0 --rm /path/to/file_or_directory
      Print a safe rm command for the given path (command only, not executed).
      Path must exist and should be under your home directory.

  $0 --help
      Show this help.

Review the report carefully before removing anything.
EOF
}

print_rm_command() {
    local path="$1"
    if [[ ! -e "$path" ]]; then
        echo "Error: path does not exist: $path" >&2
        exit 1
    fi
    # Resolve to absolute path for clarity
    local abs
    abs=$(cd "$(dirname "$path")" && pwd)/$(basename "$path")
    if [[ "$abs" != "$HOME"* ]]; then
        echo "Warning: path is outside your home directory ($HOME)." >&2
        echo "Review carefully before running the command." >&2
    fi
    # Always quote and use -- to be safe with special characters
    echo "rm -rf -- \"$abs\""
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    usage
    exit 0
fi

if [[ "${1:-}" == "--rm" ]]; then
    if [[ -z "${2:-}" ]]; then
        echo "Error: --rm requires a path argument" >&2
        usage
        exit 1
    fi
    print_rm_command "$2"
    exit 0
fi

# ---------- Generate report ----------
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="${REPORT_PREFIX}_${TIMESTAMP}.txt"

{
    echo "=== macOS Cleanup Space Report ==="
    echo "Generated: $(date)"
    echo "Home:      $HOME"
    echo "User:      $(whoami)"
    echo ""

    echo "=== Largest top-level items in home (top ${TOP_DIRS}) ==="
    # Include hidden dirs; ignore permission errors
    du -sh "$HOME"/* "$HOME"/.[!.]* "$HOME"/..?* 2>/dev/null \
        | sort -hr \
        | head -n "$TOP_DIRS" \
        || true
    echo ""

    echo "=== Common non-critical / cache / temp locations ==="
    # List of typical safe-to-review locations on macOS
    CANDIDATE_DIRS=(
        "$HOME/Library/Caches"
        "$HOME/Library/Logs"
        "$HOME/.npm"
        "$HOME/.cache"
        "$HOME/.local/share/Trash"
        "$HOME/Downloads"
        "$HOME/Library/Developer/Xcode/DerivedData"
        "$HOME/Library/Developer/Xcode/iOS DeviceSupport"
        "$HOME/Library/Application Support/Google/Chrome/Default/Cache"
        "$HOME/Library/Application Support/Google/Chrome/Default/Code Cache"
        "$HOME/Library/Application Support/Slack"
        "$HOME/Library/Application Support/Code/CachedData"
        "$HOME/Library/Application Support/Code/Cache"
        "$HOME/Library/Containers/com.docker.docker"
        "$HOME/Library/Group Containers/group.com.docker"
        "$HOME/.Trash"
    )

    for dir in "${CANDIDATE_DIRS[@]}"; do
        if [[ -d "$dir" ]]; then
            echo "--- $dir ---"
            du -sh "$dir" 2>/dev/null || echo "(unable to measure)"
            # Show a few of the largest children if any
            if [[ -n "$(ls -A "$dir" 2>/dev/null || true)" ]]; then
                du -sh "$dir"/* "$dir"/.[!.]* 2>/dev/null \
                    | sort -hr \
                    | head -5 \
                    || true
            fi
            echo ""
        fi
    done

    echo "=== Large files (>100 MB) under home (sample) ==="
    echo "(Limited to $TOP_LARGE_FILES entries; excludes some container paths)"
    # Avoid noisy permission errors and a few known heavy/system-ish paths
    find "$HOME" -type f -size "$MIN_FILE_SIZE" \
        -not -path "*/Library/Containers/*" \
        -not -path "*/.Trash/*" \
        -not -path "*/Library/Application Support/MobileSync/*" \
        2>/dev/null \
        | head -n "$TOP_LARGE_FILES" \
        | while IFS= read -r f; do
            # ls -lh for human-readable size; fall back if needed
            ls -lh "$f" 2>/dev/null || echo "$f"
        done
    echo ""

    echo "=== Notes ==="
    echo "- This is a review report only. Nothing has been deleted."
    echo "- To get a removal command for a specific item from the report, run:"
    echo "    $0 --rm /full/path/to/item"
    echo "  It prints the command only; you must run it yourself if you decide to."
    echo "- Prefer removing caches, logs, Downloads, DerivedData, node_modules,"
    echo "  and similar regenerable items. Leave Documents, Desktop, Photos,"
    echo "  and Mail data alone unless you are certain."
    echo "- Always double-check the path before executing any rm command."
} > "$REPORT_FILE"

echo "Report written to: $REPORT_FILE"
echo ""
echo "Next steps:"
echo "  1. Review the report:  less \"$REPORT_FILE\"  (or open in any editor)"
echo "  2. For a specific path you want to remove, get the command only:"
echo "       $0 --rm /path/from/the/report"
echo "  3. Copy/paste and run the printed command yourself if you confirm it is safe."
