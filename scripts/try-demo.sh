#!/bin/zsh
# Opens a fresh copy of the demo workbook in Fylladio, so the file in the repo stays untouched.
# Usage: try-demo.sh   (copy goes to ~/Documents/Fylladio demo.pdf and is replaced on each run)
set -euo pipefail
cd "$(dirname "$0")/.."
COPY="$HOME/Documents/Fylladio demo.pdf"
cp demo/greek-study-book-demo.pdf "$COPY"
APP=dist/Fylladio.app
[[ -d $APP ]] || APP=/Applications/Fylladio.app
open -a "$APP" "$COPY"
echo "Opened a fresh copy: $COPY"
