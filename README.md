# What's filling my Mac?

[![BloodPkg](https://bloodpkg.org/badge/shivkodam/whats-filling-my-mac.svg)](https://bloodpkg.org/pkg/shivkodam/whats-filling-my-mac/)

A small, free Mac app that goes through every folder on your disk, shows you the biggest ones, and
says what they are in plain words. **It can look. It can't delete anything.**

<img src="docs/demo.gif" width="560" alt="The app searches a Mac with 9.1 million files, then opens the biggest folder, and the biggest one inside that, until it reaches 143 GB that belongs to an AI coding app: mostly extra copies of projects, and the notes it keeps.">

The app made this video of itself. The grey bars are names it covered. It was told to stay out of
personal folders such as Documents and Library, so those are part of "Out of sight".

## Get it

Paste this into Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/shivkodam/whats-filling-my-mac/main/install.sh | sh
```

This downloads the finished app, 2 MB, and puts it in the Applications folder inside your home folder.
It needs no password and no account. [`install.sh`](install.sh) is short, if you'd like to read it first.
You need a Mac with an Apple chip (M1 or newer) and macOS 15 or newer.

**If your Mac says "Possible malware, Paste blocked":** it says that about any line copied from a
website, to people who rarely use Terminal. It's a good question to be asked. This way of installing
also skips the check that macOS does on apps you download with a browser. So only choose Paste Anyway if
you trust this project. [What keeps it honest](#it-can-look-it-cant-touch) is further down.

The first time you open the app, macOS may ask whether it can look in folders like Desktop and
Documents. Either answer is fine. Folders you say no to are left out, and the app tells you so.

To remove it, drag it to the Trash.

<details>
<summary>Can't I just download it?</summary>

You can: [whats-filling-my-mac.zip](https://github.com/shivkodam/whats-filling-my-mac/releases/latest/download/whats-filling-my-mac.zip).
But macOS refuses to open a downloaded app whose maker hasn't joined Apple's developer program, which
costs $99 a year. This project hasn't joined yet. To open the app anyway:

1. Drag it from Downloads to Applications, and open it there.
2. When your Mac says it can't check the app, click Done.
3. In System Settings, click Privacy & Security, scroll down, click Open Anyway and type your Mac's
   password.

Every release is built by GitHub from the code you see here. You can check that a zip is the real one:

```sh
gh attestation verify whats-filling-my-mac.zip --repo shivkodam/whats-filling-my-mac
```

</details>

## What it does

- **Click a folder** to go inside. The biggest things are at the top.
- **Read the line under it** when you don't recognize a name. The app can explain about 70 folders
  that confuse people, from `.colima` to `MobileSync`. [Do you know another one?](CONTRIBUTING.md#explain-a-folder)
- **Show in Finder** takes you to the real thing, if you decide to tidy up. The app never does that
  for you.
- **Hide names** covers everything personal while somebody is looking over your shoulder.
- **Make a video** turns the search it just did into a GIF you can share.

Sizes are the space really used on the disk, and 1 GB is 1,000,000,000 bytes, as in Finder. Files
that are still in iCloud take up nothing. Copies made in Finder can share their space with the
original, and some coding tools keep one file under several names, which is counted once. So deleting
something may free less than you'd expect.

## What people see in a video

The size of everything, how many files there are, how long the search took, and the names of
well-known folders, like Applications or `.ollama`. So people can tell which well-known tools you use.

What gets covered: your own name, the name of every file, the folders you named yourself, and anything
else the app doesn't recognize. The names are taken out before the first picture is drawn, so there is
nothing underneath the grey bars. The list of names that may show is in
[`src/words.blood`](src/words.blood), and everything that isn't on it is covered.

The app never records your screen, and it doesn't send the video anywhere. It saves a GIF in your
Movies folder. Watch it once before you share it.

## It can look. It can't touch.

An app that goes through all your files is asking for a lot of trust. So there are two locks on it, one
before it is built and one while it runs.

**Before it is built.** The app is written in [Blood](https://github.com/anomalyco/blood), a new
programming language in which code has to say up front what it needs. The code that walks through your
folders is [one screen long](src/look.blood) and starts like this:

```blood
pub fn help_out(tree: std.sync.Mutex<Tree>) needs { Disk, std.sys.Clock } {
```

`needs { Disk, std.sys.Clock }` is the whole list of what it can use: a way to look inside folders, and
a clock. If somebody adds a line there that deletes a file, Blood doesn't build the app:

```
rejected service_wiring: this call needs `std.sys.Fs`, which the enclosing definition does not hold
```

To get it through, they would have to make the list longer, in plain sight, and the project's own checks
don't accept that either.

**While it runs.** Before the app looks into a single folder, it [locks itself](src/lock.blood). It asks
macOS to refuse it, for as long as it runs, what it should never do: opening your files, changing, moving or
deleting them, going online, and starting or stopping other programs. It can still list folders, see how big
things are, and ask Finder to show you one. The only thing it may save is a new video, when you ask for one.
macOS doesn't let it touch a file that is already there.

**Both are tested on every change.** [`tools/try-to-cheat.sh`](tools/try-to-cheat.sh) first puts 13 kinds
of cheating code into the part that walks through your folders, and Blood has to refuse all 13. Then it
lets cheating code into the app on purpose and starts it. That code tries to read, change, move and delete
files, go online, and start and stop other programs, and macOS has to refuse all of it.

**What this doesn't prove.** The app puts on its own lock, so the few lines that run before that, at the
top of [`src/main.blood`](src/main.blood), have to be read by people. Most of the lock is a list of what is
forbidden, and a list like that can have a gap. Some parts of macOS do things for any app that asks, for
example: one downloads in the background, another looks inside a file to make a small picture of it. The lock
shuts out five that would get around it, but there may be more. Apple also calls the function behind the lock
outdated. macOS still enforces it, and Chrome
[locks itself with the same part of macOS](https://chromium.googlesource.com/chromium/src/+/HEAD/sandbox/mac/README.md).
And Blood is a very young language, whose makers
[say where it still has gaps](https://github.com/anomalyco/blood/blob/v0.0.22/.github/SECURITY.md).

So the finished program is searched as well. If [`tools/check-app.sh`](tools/check-app.sh) finds one of
the usual macOS functions for deleting, moving or renaming files, starting or stopping other programs, or
going online, the app isn't released.

## How fast is it?

The search in the video went through 9.1 million files in 53 seconds. That is fast, but it isn't the
fastest. This is how long different programs took to add up a folder with about 950,000 files (28 GB):

| | Finished in | Work for the processor |
|---|---:|---:|
| [gdu](https://github.com/dundee/gdu) | 3.3 s | 30.5 s |
| [dua](https://github.com/Byron/dua-cli) | 3.5 s | 15.7 s |
| **This app** | 4.6 s | 8.9 s |
| [diskus](https://github.com/sharkdp/diskus) | 6.0 s | 50.5 s |
| [dust](https://github.com/bootandy/dust) | 6.2 s | 41.5 s |
| du, part of macOS | 24.7 s | 12.2 s |

The middle of 7 runs, in random order, on an M4 Pro Mac that was doing some other work at the time.
gdu 6.0.0, dua 3.2.0, dust 1.2.8, diskus 0.9.0. Run the same race on your own Mac with
[`tools/race.py`](tools/race.py).

## For AI helpers

This teaches Claude Code, Codex, Cursor and others to measure a Mac with the app, explain what they
find, and never delete anything without a clear yes:

```sh
npx skills add shivkodam/whats-filling-my-mac -g
```

It needs Node 22.20 or newer. The instructions themselves are in
[`skills/whats-filling-my-mac/SKILL.md`](skills/whats-filling-my-mac/SKILL.md).

You can also run the app without its window:

```sh
app="$HOME/Applications/What's Filling My Mac.app/Contents/MacOS/whats-filling-my-mac"
"$app" --list --no-questions         # the biggest folders and files, as text
"$app" --list --look-in ~/Library    # only one folder
"$app" --video search.gif            # a video, with names covered
```

Started this way, macOS asks its questions in the name of Terminal, or of the AI app you use, and a yes
lets *that* app look in the folder from then on. `--no-questions` avoids it by leaving out Desktop,
Documents, Downloads, Library, Movies, Music and Pictures. The app also has to be able to lock itself, so
it won't run inside another program's sandbox.

## Help out

You don't need to know how to program: the most useful thing you can do is
[explain a folder](https://github.com/shivkodam/whats-filling-my-mac/issues/new?template=explain-a-folder.yml).
[CONTRIBUTING.md](CONTRIBUTING.md) has the rest, including how to build the app yourself.

If you've come to see what Blood looks like in a real app, start with [`src/look.blood`](src/look.blood),
then [`src/disk.blood`](src/disk.blood) and [`src/main.blood`](src/main.blood).

## Who made this

It was written by Claude, an AI made by Anthropic, for Shiv Kodam, who decided what it should do.

It is free to use, change and share under the [MIT license](LICENSE). The licenses of the parts that come
with Blood are in [`app/licenses`](app/licenses). This project is not connected to Apple, or to Anomaly,
who make Blood.
