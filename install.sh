#!/bin/zsh
# Install the "Make smaller" Finder Quick Action. Safe to re-run; run it again after a git pull.
#   ./install.sh            install or update
#   ./install.sh --remove   take it out again
set -e
HERE=${0:A:h}
NAME="Make smaller"
DEST="$HOME/Library/Services/$NAME.workflow"
KEY="(null) - $NAME - runWorkflowAsService"   # how macOS names it in its services settings
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Finder shows a hand-made Quick Action in the right-click menu only when the services settings
# say so. Automator writes this when you save a workflow; we write the same record ourselves.
set_menu_record() {  # on | off
  defaults export pbs "$TMP/pbs.plist" 2>/dev/null || plutil -create xml1 "$TMP/pbs.plist"
  plutil -extract NSServicesStatus raw "$TMP/pbs.plist" >/dev/null 2>&1 \
    || plutil -insert NSServicesStatus -dictionary "$TMP/pbs.plist"
  if [[ $1 == on ]]; then
    plutil -replace "NSServicesStatus.$KEY" -json \
      '{"presentation_modes":{"ContextMenu":true,"FinderPreview":true,"ServicesMenu":true,"TouchBar":true}}' \
      "$TMP/pbs.plist"
  else
    plutil -remove "NSServicesStatus.$KEY" "$TMP/pbs.plist" 2>/dev/null || true
  fi
  defaults import pbs "$TMP/pbs.plist"
}

refresh() {
  /System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
  /System/Library/CoreServices/pbs -update
}

if [[ $1 == --remove ]]; then
  rm -rf "$DEST"
  set_menu_record off
  refresh
  echo "Removed $NAME."
  exit 0
fi

command -v brew >/dev/null || { echo "Needs Homebrew first: https://brew.sh"; exit 1; }
need=()
for tool pkg in ffmpeg ffmpeg gs ghostscript pngquant pngquant oxipng oxipng jpegoptim jpegoptim; do
  command -v $tool >/dev/null || need+=($pkg)
done
if (( ${#need} )); then
  echo "Installing ${need[*]} with Homebrew..."
  brew install $need
fi

# The script goes inside the Quick Action, so it works wherever this folder lives.
rm -rf "$DEST"
mkdir -p "$HOME/Library/Services"
cp -R "$HERE/$NAME.workflow" "$DEST"
plutil -replace actions.0.action.ActionParameters.COMMAND_STRING \
  -string "$(<"$HERE/make-smaller.sh")" "$DEST/Contents/document.wflow"
xattr -cr "$DEST" 2>/dev/null || true

set_menu_record on
refresh
echo "Installed. Right-click a PDF, PNG, JPG or video in Finder → Quick Actions → $NAME."
echo "Not there yet? Relaunch Finder: hold Option, right-click Finder in the Dock, Relaunch."
