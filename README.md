<img src="icon/icon.png" width="128" alt="">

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

Open Terminal (in Applications → Utilities) and paste this:

```sh
zsh -c "$(curl -fsSL https://raw.githubusercontent.com/fabiozc/make-smaller/main/install.sh)"
```

**No [Homebrew](https://brew.sh) on your Mac?** The installer sets it up first, with Homebrew's own installer. Press
Return when it asks, then type your Mac password. This adds 5 to 15 minutes, once, and needs an administrator account.

That's it. Right-click a file and look under **Quick Actions**. macOS asks two things once, and both times you click
**Allow**: whether Make smaller may send notifications (right after installing), and whether it may use your Desktop
or Documents folder (the first time you use it there).

**Not in the menu?** Relaunch Finder: hold Option, right-click Finder in the Dock, choose Relaunch.

**To update**, run the same line again. **To remove it:**

```sh
zsh -c "$(curl -fsSL https://raw.githubusercontent.com/fabiozc/make-smaller/main/install.sh)" - --remove
```

What the installer changes on your Mac:

- If Homebrew isn't there, it runs Homebrew's own installer, which tells you what it adds before it starts.
- It adds the tools it needs with Homebrew, if you don't have them yet: ffmpeg, Ghostscript, pngquant, oxipng,
  jpegoptim and exiftool. About 210 MB in all, most of it ffmpeg.
- It puts the Quick Action in `~/Library/Services`.
- It turns the Quick Action on in macOS's list of services, so Finder shows it in the right-click menu. It changes
  nothing else in that list.
- It builds a tiny app from [`helper/notify.swift`](helper/notify.swift), in `~/Library/Application Support/Make smaller`.
  Its only job is to show the notifications under the name Make smaller, with the icon above. Without it, macOS shows
  them as coming from Script Editor, and that's what happens if it can't be built.

Removing takes out the last three. Homebrew and its tools stay, since other apps may use them.

Like to read it first? [`install.sh`](install.sh) is about 140 lines. Or clone the repo and run `./install.sh` from it.

## How it works

| File | What it does |
|---|---|
| PDF | Ghostscript's "ebook" setting: pictures go to 150 dpi, text and lines stay sharp |
| PNG | pngquant cuts the colours where you won't see it, then oxipng packs the file. If pngquant can't keep the look, oxipng alone (lossless) |
| JPG | jpegoptim to quality 82, then exiftool removes where the photo was taken. Date, rotation and colour profile are kept |
| Video | H.264 `.mp4` at CRF 20, longest side at most 1920 px, AAC audio. Plays everywhere. No location, date or camera info |

Good to know:

- **It checks what a file really is**, not its name. A PNG saved as `.jpg` is handled as a PNG.
- **iPhone HDR videos** are turned into normal colour by Apple's own video engine, so they don't come out grey. They
  look a touch darker than in Photos.
- **It aims for "looks the same", not for a size.** Long phone videos stay fairly big (about 4 MB for 8 seconds of 1080p).
- **A PDF copy loses digital signatures** (like DocuSign) and may lose form fields. The original keeps them.
- If the copy would not be smaller, it is thrown away and the notification tells you.
- Something went wrong? The details are in `~/Library/Logs/make-smaller.log`.

You can also run it from Terminal: `./make-smaller.sh file1.mov file2.pdf`

## Your files and your privacy

- **Your original is never changed.** Every copy is a new file next to it.
- **Nothing leaves your Mac.** No uploads, no accounts, no tracking. All the work happens on your computer.
- **A copy doesn't say where you were.** You make a copy to send it, so photos lose the place they were taken (the
  date and rotation stay), and videos lose their location, date and camera info. Screenshots lose hidden extra info.
  A PDF copy keeps the title and author the original already had.
- **Keep the tools up to date** with `brew upgrade` now and then. They open whatever file you give them, like any
  viewer does, and updates fix security problems. Ghostscript runs in its safe mode.

## License

MIT
