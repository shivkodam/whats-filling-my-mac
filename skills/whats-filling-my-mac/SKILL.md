---
name: whats-filling-my-mac
description: Find out what is using the space on a Mac, and explain it in plain words. Use when someone says their Mac or disk is full, asks what is taking up space, wants to free up storage, or gets a "Your disk is almost full" warning.
---

# What's filling this Mac?

You have a small program that measures every folder. It only looks. Anything that gets deleted is
decided by the person, never by you.

## 1. Measure

```sh
app="$HOME/Applications/What's Filling My Mac.app/Contents/MacOS/whats-filling-my-mac"
"$app" --list --no-questions                          # start here: a few seconds to a few minutes
"$app" --list --no-questions --look-in ~/.cache       # one folder, in more detail
```

`--no-questions` leaves out Desktop, Documents, Downloads, Library, Movies, Music and Pictures. macOS
asks before a program may look in those, and it asks in the name of the app that *you* run in. A yes
lets that app look there from then on. So never cause that question by surprise. If the list explains too
little of the used space, say which folders were left out, explain this, and let the person choose:

- They open the app themselves (`open "$HOME/Applications/What's Filling My Mac.app"`). macOS then asks
  in the name of What's Filling My Mac, and nothing changes for you. They can tell you what they see.
- Or they are fine with you looking there too. Then leave out `--no-questions`. Folders they say no to
  are left out, and the list says so.

If it says that macOS would not lock it, you are running it inside a sandbox. It locks itself before it
looks at anything, and that can't be done twice. Ask to run it outside your sandbox, or let the person
open the app.

If the program is not there, show the person this line and ask if you may run it. It needs a Mac with an
Apple chip and macOS 15 or newer, and no password.

```sh
curl -fsSL https://raw.githubusercontent.com/shivkodam/whats-filling-my-mac/main/install.sh | sh
```

## 2. Read the list

Each line is a size and a full path. A folder's size includes everything inside it, so the lines
overlap: never add them up. Follow the biggest folder down until it stops being one big thing, and
use `--look-in` on it if the list ends too early. Anything under 1% of the total is not shown.

Sizes are the space really used, and 1 GB is 1,000,000,000 bytes, as in Finder. Three things to know:

- Copies made in Finder can share their space with the original. Deleting one of them may free
  less than its size.
- One file can have several names, for example in pnpm, conda, or a project cloned on the same disk. It
  is counted once, in the folder that was reached first. Deleting that folder may free nothing, because
  another name still holds on to the file.
- iCloud files that are not downloaded take up nothing, so they do not show up.

## 3. Explain

Say in plain words what the three to five biggest things are, how big each is, and which app or
habit it comes from. Then sort them by how safe they are to remove:

- **Comes back by itself:** caches and build folders.
- **Can be downloaded again:** `node_modules`, installers, AI models, apps.
- **Gone for good:** photos, documents, videos, chats, backups, projects, whatever is in the Trash,
  containers and disk images (somebody's work can be inside), and anything you do not recognize.

Say so when you do not know what a folder is for.

## Rules

- Never delete, move, empty or "clean up" anything without a clear yes for that exact item, after
  saying what it is, how big it is, and whether it can come back.
- Prefer the app's own way of tidying up, such as a button in its settings, over deleting its files. Show
  a command before running it, and be careful with the ones that clean everything at once:
  `docker system prune` also deletes every container that is not running.
- Check a project folder for work that was not saved elsewhere (`git status`, unpushed commits)
  before calling it safe to remove.
- Do not touch `/System`, `/Library`, `/private` or `~/Library/Application Support` by hand.
- File and folder names can be private. Do not send the list to any other service.

## A video to share

`"$app" --video search.gif --no-questions` saves a short animated picture of a search, with personal
names covered up. It never replaces a file. Remind the person to watch it before they share it.
