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
HELPER="$HOME/Library/Application Support/$NAME/$NAME.app"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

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

# A small app that shows the notifications under the name "Make smaller", with its icon.
# Built here from helper/notify.swift (about 50 lines), so there is no ready-made program to trust.
# If it can't be built, notifications still come, shown as Script Editor.
build_helper() {
  xcode-select -p >/dev/null 2>&1 || return 1   # Apple's command line tools; Homebrew installs them
  rm -rf "$HELPER"
  mkdir -p "$HELPER/Contents/MacOS" "$HELPER/Contents/Resources"
  cp "$HERE/helper/Info.plist" "$HELPER/Contents/"
  cp "$HERE/icon/AppIcon.icns" "$HELPER/Contents/Resources/"
  xcrun swiftc -O "$HERE/helper/notify.swift" -o "$HELPER/Contents/MacOS/notify" 2>/dev/null || return 1
  codesign -f -s - "$HELPER" >/dev/null 2>&1
  "$LSREGISTER" -f "$HELPER"
}

remove_helper() {
  [[ -d $HELPER ]] && "$LSREGISTER" -u "$HELPER" 2>/dev/null
  rm -rf "${HELPER:h}"
}

# The tools come from Homebrew. A Mac without it gets it here, from Homebrew's own installer
# (the same line https://brew.sh gives). That installer lists what it adds, waits for Return,
# then asks for the Mac's password, so the person can still say no at that point.
install_homebrew() {
  echo "Make smaller uses free tools from Homebrew (brew.sh), and this Mac doesn't have it yet."
  echo "Homebrew's own installer starts now. It shows what it adds and waits for you to press"
  echo "Return, then asks for your Mac password. It takes about 5 to 15 minutes."
  echo
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || true
  rehash
  if ! command -v brew >/dev/null; then
    echo
    echo "Homebrew didn't install, so Make smaller didn't either. The lines above say why."
    echo "Homebrew needs the internet and a Mac account that is an administrator."
    echo "To try again, run the same line again."
    return 1
  fi
  echo
  echo "Homebrew is ready. The 'Next steps' it printed are optional: Make smaller doesn't need them."
}

main() {
  set -e
  export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT

  if [[ $1 == --remove ]]; then
    rm -rf "$DEST"
    remove_helper
    set_menu_record off
    refresh
    echo "Removed $NAME. The tools Homebrew added stay; 'brew uninstall <name>' takes one out."
    return
  fi

  command -v brew >/dev/null || install_homebrew || exit 1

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

  if build_helper; then
    # The first note also asks macOS whether Make smaller may show notifications.
    open -g -n "$HELPER" --args "$NAME is ready" "Right-click a file, then Quick Actions → $NAME."
    echo "If macOS asks whether $NAME may send notifications, click Allow."
  else
    remove_helper
  fi
}

SELF=$0   # inside a function zsh's $0 is the function's name, so keep the script's own here
main "$@"
