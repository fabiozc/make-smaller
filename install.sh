#!/bin/zsh
# Install the "Make smaller" Finder Quick Action. Safe to re-run: running it again updates it.
#
# From Terminal, no download needed:
#   zsh -c "$(curl -fsSL https://raw.githubusercontent.com/fabiozc/make-smaller/main/install.sh)"
# Or from a copy of the repo:
#   ./install.sh            install or update
#   ./install.sh --remove   take it out again
#
# Everything sits inside main(), which runs on the last line, so a download cut off halfway runs nothing.

NAME="Make smaller"
REPO="https://github.com/fabiozc/make-smaller"
DEST="$HOME/Library/Services/$NAME.workflow"
KEY="(null) - $NAME - runWorkflowAsService"   # how macOS names it in its services settings

# Finder shows a hand-made Quick Action in the right-click menu only when the services settings
# say so. Automator writes this when you save a workflow; we write the same record ourselves.
# Only the NSServicesStatus list is rewritten, never the rest of those settings.
set_menu_record() {  # on | off
  defaults export pbs "$TMP/pbs.plist"   # a Mac that has none yet gives an empty list
  plutil -extract NSServicesStatus xml1 -o "$TMP/status.plist" "$TMP/pbs.plist" 2>/dev/null \
    || plutil -create xml1 "$TMP/status.plist"
  if [[ $1 == on ]]; then
    plutil -replace "$KEY" -json \
      '{"presentation_modes":{"ContextMenu":true,"FinderPreview":true,"ServicesMenu":true,"TouchBar":true}}' \
      "$TMP/status.plist"
  else
    plutil -remove "$KEY" "$TMP/status.plist" 2>/dev/null || true
  fi
  defaults write pbs NSServicesStatus "$(<"$TMP/status.plist")"
}

refresh() {
  /System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
  /System/Library/CoreServices/pbs -update
}

main() {
  set -e
  export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT

  if [[ $1 == --remove ]]; then
    rm -rf "$DEST"
    set_menu_record off
    refresh
    echo "Removed $NAME. The tools Homebrew added stay; 'brew uninstall <name>' takes one out."
    return
  fi

  if ! command -v brew >/dev/null; then
    echo "Make smaller needs Homebrew first. Install it with the line on https://brew.sh,"
    echo "then run this again."
    exit 1
  fi

  need=()
  for tool pkg in ffmpeg ffmpeg gs ghostscript pngquant pngquant oxipng oxipng \
                  jpegoptim jpegoptim exiftool exiftool; do
    command -v $tool >/dev/null || need+=($pkg)
  done
  if (( ${#need} )); then
    echo "Installing ${need[*]} with Homebrew..."
    brew install $need
  fi

  # Run from a copy of the repo: use its files. Run with curl: fetch them from GitHub.
  if [[ -f $SELF && -f ${SELF:A:h}/make-smaller.sh ]]; then
    HERE=${SELF:A:h}
  else
    echo "Downloading $NAME..."
    curl -fsSL "$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP"
    HERE="$TMP/make-smaller-main"
  fi

  # The script goes inside the Quick Action, so it works on its own once installed.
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
}

SELF=$0   # inside a function zsh's $0 is the function's name, so keep the script's own here
main "$@"
