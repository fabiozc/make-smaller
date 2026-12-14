#!/bin/zsh
# Make smaller: a Finder Quick Action. Right-click files → Quick Actions → Make smaller.
#
# Puts a smaller copy next to each file, "<name> (small).<ext>". Never changes the original.
# If the copy would not be smaller, it is thrown away and the notification says so.
#
#   PDF    Ghostscript, "ebook" setting: pictures to 150 dpi, text and lines stay sharp.
#   PNG    pngquant (fewer colours, looks the same), then oxipng. Lossless oxipng if pngquant
#          can't keep the look.
#   JPG    jpegoptim to quality 82, then exiftool removes where the photo was taken (GPS).
#          Date, rotation and colour profile are kept.
#   Video  H.264 .mp4, CRF 20, long side at most 1920 px. iPhone HDR clips are turned into
#          normal colour by Apple's own video engine (VideoToolbox), or they would look grey.
#          The copy carries no location, date or camera info.
#
# Copies are made to be sent, so none of them says where you were. Nothing leaves your Mac.
#
# Install: ./install.sh (puts this script inside the Quick Action). Also runs on its own:
#   ./make-smaller.sh file1.mov file2.pdf ...
# Errors go to ~/Library/Logs/make-smaller.log.
# https://github.com/fabiozc/make-smaller · MIT

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
LOG="$HOME/Library/Logs/make-smaller.log"
TITLE="Make smaller"

HELPER="$HOME/Library/Application Support/Make smaller/Make smaller.app"

notify() {  # message. Shown under the name "Make smaller" by the helper install.sh builds,
            # or by Apple's script tool (shown as Script Editor) when there is no helper.
  [[ -x $HELPER/Contents/MacOS/notify ]] && open -g -n "$HELPER" --args "$TITLE" "$1" && return
  osascript - "$TITLE" "$1" <<'EOF' >/dev/null 2>&1
on run argv
  display notification (item 2 of argv) with title (item 1 of argv)
end run
EOF
}

human() {  # bytes → "1.2 MB" or "820 KB", like Finder shows it
  if (( $1 >= 1000000 )); then printf "%.1f MB" $(( $1 / 1000000.0 ))
  else printf "%d KB" $(( ($1 + 500) / 1000 )); fi
}

free_path() {  # dir name ext → "<name> (small).<ext>", or "(small 2)" if that exists
  local p="$1/$2 (small).$3" n=2
  while [[ -e $p ]]; do p="$1/$2 (small $n).$3"; (( n++ )); done
  print -r -- "$p"
}

shrink_pdf() {
  # Ghostscript reads % in the output name as a page number, so a single % is written %%.
  gs -q -dNOPAUSE -dBATCH -dSAFER -sDEVICE=pdfwrite -dCompatibilityLevel=1.5 \
     -dPDFSETTINGS=/ebook -dDetectDuplicateImages=true -sOutputFile="${2//\%/%%}" "$1"
}

shrink_png() {
  if pngquant --quality=65-90 --speed 1 --output "$2" -- "$1"; then
    oxipng -q -o 3 --strip safe "$2"
  else
    rm -f "$2"
    oxipng -q -o 3 --strip safe --out "$2" "$1"
  fi
}

shrink_jpg() {
  cp "$1" "$2" && jpegoptim -q --max=82 --all-progressive "$2" >/dev/null &&
    exiftool -q -q -overwrite_original -gps:all= '-xmp:gps*=' "$2"
}

shrink_video() {
  local trc vf fit
  local -a hw color
  trc=$(ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of csv=p=0 "$1")
  # Long side at most 1920 px (never upscale), and even sizes, which H.264 needs.
  fit="scale=w='if(gte(iw,ih),min(iw,1920),-2)':h='if(gte(iw,ih),-2,min(ih,1920))',scale=trunc(iw/2)*2:trunc(ih/2)*2"
  if [[ $trc == arib-std-b67 || $trc == smpte2084 ]]; then
    # HDR (iPhone records HLG). Rotate in software first, then Apple's engine maps it to normal colour.
    hw=(-init_hw_device videotoolbox=vt -filter_hw_device vt)
    vf="format=p010le,hwupload,scale_vt=color_matrix=bt709:color_primaries=bt709:color_transfer=bt709,hwdownload,format=p010le,$fit,format=yuv420p"
    color=(-colorspace bt709 -color_primaries bt709 -color_trc bt709)
  else
    vf="$fit,format=yuv420p"
  fi
  ffmpeg -nostdin -hide_banner -loglevel error -y $hw -hwaccel videotoolbox -i "$1" \
    -map 0:v:0 -map '0:a:0?' -vf "$vf" \
    -c:v libx264 -preset slow -crf 20 $color -fps_mode passthrough \
    -c:a aac -b:a 128k -movflags +faststart "$2"
}

typeset -i bytes_in=0 bytes_out=0
typeset -a done_names already failed skipped

for f in "$@"; do
  [[ -f $f ]] || continue
  name=${f:t} dir=${f:h} base=${f:t:r} ext=${f:e}
  # By what the file really is, not its name: a PNG saved as .jpg is common.
  case $(file -b --mime-type "$f") in
    application/pdf) kind=pdf ;;
    image/png)       kind=png ;;
    image/jpeg)      kind=jpg ;;
    video/*)         kind=video; ext=mp4 ;;
    *) skipped+=("$name"); continue ;;
  esac

  out=$(free_path "$dir" "$base" "$ext")
  before=$(stat -f%z "$f")
  [[ $kind == video ]] && notify "Working on $name. Videos take about as long as they play."
  print -r -- "$(date '+%F %T') $kind: $f" >>"$LOG"

  if shrink_$kind "$f" "$out" 2>>"$LOG" && [[ -s $out ]]; then
    after=$(stat -f%z "$out")
    if (( after < before )); then
      bytes_in+=before; bytes_out+=after; done_names+=("$base")
      print -r -- "  $(human $before) → $(human $after)" >>"$LOG"
    else
      rm -f "$out"; already+=("$name")
      print -r -- "  not smaller, removed" >>"$LOG"
    fi
  else
    rm -f "$out"; failed+=("$name")
    print -r -- "  failed" >>"$LOG"
  fi
done

lines=()
if (( ${#done_names} == 1 )); then
  pct=$(( 100 - bytes_out * 100 / bytes_in ))
  lines+=("Done! ${done_names[1]} went from $(human $bytes_in) to $(human $bytes_out), $pct% smaller.")
elif (( ${#done_names} > 1 )); then
  lines+=("Done! ${#done_names} files went from $(human $bytes_in) to $(human $bytes_out).")
fi
(( ${#already} == 1 )) && lines+=("${already[1]} was already as small as it gets, so I left it alone.")
(( ${#already} > 1 ))  && lines+=("${#already} files were already as small as they get.")
(( ${#failed} ))       && lines+=("Couldn't make ${(j:, :)failed} smaller.")
(( ${#skipped} ))      && lines+=("Skipped ${(j:, :)skipped}: only PDFs, PNGs, JPGs and videos.")
(( ${#lines} )) && notify "${(j: :)lines}"
exit 0
