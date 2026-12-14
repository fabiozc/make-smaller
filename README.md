# Make smaller

Right-click a file on your Mac, choose **Quick Actions → Make smaller**, and get a much smaller copy that looks the same.

Works on **PDFs, PNGs, JPGs and videos**. Select one file or many. The copy appears next to the original, named
`name (small)`, and a notification tells you how much you saved. Your original is never changed.

I made it to get a screen recording under GitHub's 10 MB upload limit. It went from 11.3 MB to 0.9 MB and looked the same.

## What you can expect

Real files, tested on macOS 27:

| File | Before | After |
|---|---|---|
| Screen recording, 31 s | 11.3 MB | 0.9 MB |
| iPhone HDR video, 8 s | 9.2 MB | 4.1 MB |
| 44-page PDF | 2.8 MB | 1.9 MB |
| Screenshot (PNG) | 684 KB | 193 KB |
| Photo (JPG) | 346 KB | 159 KB |

## Install

You need [Homebrew](https://brew.sh). Then, in Terminal:

```sh
git clone https://github.com/fabiozc/make-smaller.git
cd make-smaller
./install.sh
```

The installer adds any missing tools with Homebrew (ffmpeg, Ghostscript, pngquant, oxipng, jpegoptim) and puts the
Quick Action in `~/Library/Services`. The first time you use it on your Desktop or in Documents, macOS may ask for
permission. Click Allow.

**Not in the menu?** Relaunch Finder: hold Option, right-click Finder in the Dock, choose Relaunch.

To update: `git pull`, then `./install.sh` again. To remove it: `./install.sh --remove`.

## How it works

| File | What it does |
|---|---|
| PDF | Ghostscript's "ebook" setting: pictures go to 150 dpi, text and lines stay sharp |
| PNG | pngquant cuts the colours where you won't see it, then oxipng packs the file. If pngquant can't keep the look, oxipng alone (lossless) |
| JPG | jpegoptim to quality 82. Date, place, rotation and colour profile are kept |
| Video | H.264 `.mp4` at CRF 20, longest side at most 1920 px, AAC audio. Plays everywhere |

Good to know:

- **It checks what a file really is**, not its name. A PNG saved as `.jpg` is handled as a PNG.
- **iPhone HDR videos** are turned into normal colour by Apple's own video engine, so they don't come out grey. They
  look a touch darker than in Photos.
- **It aims for "looks the same", not for a size.** Long phone videos stay fairly big (about 4 MB for 8 seconds of 1080p).
- **A PDF copy loses digital signatures** (like DocuSign) and may lose form fields. The original keeps them.
- If the copy would not be smaller, it is thrown away and the notification tells you.
- Something went wrong? The details are in `~/Library/Logs/make-smaller.log`.

You can also run it from Terminal: `./make-smaller.sh file1.mov file2.pdf`

## License

MIT
