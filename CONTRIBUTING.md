# Helping out

You don't need to know how to program to help with this.

## Explain a folder

The most useful thing in this app is the line under a confusing folder that says what it is for.
It knows about 70 folders so far, and Macs have many more. If you know what some odd folder is,
[tell us](https://github.com/shivkodam/whats-filling-my-mac/issues/new?template=explain-a-folder.yml).

If you'd like to add it yourself, it is one line in [`src/words.blood`](src/words.blood):

```blood
"/Library/Caches" => "Copies kept so apps run faster"
```

- Write it for somebody who has never programmed, in 45 characters or fewer. More doesn't fit.
- Say what it is, not whether to delete it.
- Folders in that list keep their names in videos, so only add names that say nothing about the
  person whose Mac it is.

## Change the app

You need a Mac with an Apple chip, macOS 15 or newer, Apple's command line tools
(`xcode-select --install`) and [Blood](https://github.com/anomalyco/blood#get-started).
Blood fetches the exact version this project uses by itself.

```sh
blood pkg fetch   # once, at the start: downloads the parts of Blood that this app uses
blood test        # while you work
blood lint        # advice about your code; ignore what it says about Blood's own packages
./make-app.sh     # everything: checks, tests, attempts to cheat, and the app in ~/Applications
```

Start with [`src/look.blood`](src/look.blood). It is about 30 lines, and it is the heart of the app.

## Ground rules

- **The app only looks.** `help_out` in `src/look.blood` keeps exactly `needs { Disk, std.sys.Clock }`,
  `Disk` keeps its two abilities, and the lock in `src/lock.blood` never gets looser. Changes that delete
  files belong in another app.
- **No name a person chose is ever in a video.** A name shows only if it is marked as common.
- **Nothing goes online.** No accounts, no counting of users, no update checks.
- Give new behavior a test. Run a test against broken code once, to see that it can fail.
- Plain words, in the app and in the code.

These files hold the promise together, so a change to them is read most carefully: everything in `tools/`
and `.github/`, and `disk.blood`, `mac_disk.blood`, `lock.blood` and `main.blood` in `src/`.

Using an AI helper is fine, and most of this app was made with one. Read and try what it
made before you send it, and be ready to talk about it in your own words.

## Ideas

- More folders explained.
- A light version of the window.
- Other languages.
- Videos as MP4, which are smaller than GIFs.
- A lock that lists what is allowed, instead of what is forbidden. It has to work on every macOS from 15 on.
- Older Macs with an Intel chip. Blood would have to support them first.
