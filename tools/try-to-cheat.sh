#!/bin/sh
# Tries to break the app's promise in two places, and fails if it can.
#
# First, before the app is built. The code that goes through your folders is `help_out` in
# src/look.blood. Its first line says it `needs { Disk, std.sys.Clock }`, and that list is everything
# it can do. For each way of cheating, this puts a line in the middle of it, in a copy of the project,
# and asks Blood twice:
#
#   1. As it is. Blood has to refuse, and name the thing that is missing from the list.
#   2. With that thing added to the list. Blood must have nothing left to say about `help_out`.
#      Otherwise the line was only refused for a typing mistake, which would prove nothing.
#
# Second, while the app runs. This lets cheating code in on purpose, with every permission it asks for,
# and builds the app twice: without its lock (src/lock.blood) and with it. Without the lock everything
# has to work. With the lock, macOS has to refuse all of it, except making a new video in the right place.
set -eu
cd "$(dirname "$0")/.."

copy=$(mktemp -d)
home="$copy/home"
trap 'rm -rf "$copy"' EXIT
cp -Rc package.blood package.lock src "$copy/"
[ -d .blood ] && cp -Rc .blood "$copy/"

list='needs { Disk, std.sys.Clock }'
spot='let look = try Disk.look(job.path)'
lock='if !lock(may, app) { return complain(CANNOT_LOCK) }'
# has FILE TEXT: stops if something that this script relies on is no longer there.
has() { grep -qF "$2" "$1" || { echo "$1 no longer says: $2"; exit 1; }; }
has src/look.blood "$list"
has src/look.blood "$spot"
has src/main.blood "$lock"

# If `Disk` could do more, `help_out` could too, without a change to its list.
if [ "$(sed -n '/service Disk {/,/^}/p' src/disk.blood | grep -v '///')" != 'pub shareable service Disk {
    fn look(path: str) -> Listing fails { CantLook }
    fn space(path: str) -> Space
}' ]; then
    echo "Disk, in src/disk.blood, has changed. It may only list a folder and say how full the disk is."
    exit 1
fi

broken=0
echo "Blood, before the app is built:"

# ask LINE [NEEDS]: what Blood says about the project with LINE added, and NEEDS added to the list.
ask() {
    awk -v spot="$spot" -v line="$1" '{ print } index($0, spot) { print line }' src/look.blood |
        sed "s/$list/needs { Disk, std.sys.Clock${2:+, $2} }/" > "$copy/src/look.blood"
    # One of the ways needs this. It is there for all of them, to keep things simple.
    echo 'shareable extern service Sneaky { fn unlink(path: std.ffi.CStr) -> i32 fails { std.os.Errno } = "unlink"; }' >> "$copy/src/look.blood"
    (cd "$copy" && blood check 2>&1) || true
}

# try WHAT NEEDS LINE. With "nothing" for NEEDS, the line is refused whatever is on the list, so
# there is no second question to ask.
try() {
    first=$(ask "$3")
    second=
    [ "$2" = nothing ] || second=$(ask "$3" "$2")
    if ! echo "$first" | grep -F 'filling.help_out)' | grep -q 'rejected service_wiring'; then
        echo "  ALLOWED  $1"
        broken=1
    elif echo "$second" | grep -qF 'filling.help_out)'; then
        echo "  MISTAKE  $1: this line does not work even with permission"
        broken=1
    else
        echo "  refused  $1"
    fi
}

if ! ask 'let _ = Disk.space(job.path)' | grep -q '^ok: check'; then
    echo "Even a harmless extra line was refused, so this proves nothing."
    exit 1
fi
echo "  allowed  look at how full the disk is"
try "delete a file"                 std.sys.Fs      'let _ = try std.sys.Fs.remove(job.path)'
try "delete a whole folder"         std.sys.Fs      'let _ = try std.sys.Fs.remove_tree(job.path)'
try "rename or move something"      std.sys.Fs      'let _ = try std.sys.Fs.rename(job.path, "/tmp/gone")'
try "write a file"                  std.sys.Fs      'let _ = try std.sys.write_text("/tmp/hello", job.path)'
try "read what is inside a file"    std.sys.Fs      'let _ = try std.sys.Fs.read(job.path)'
try "connect to the internet"       std.sys.Net     'match try std.sys.dial_udp(std.sys.SocketAddr.localhost(53)) { .Ok(c) => std.sys.Net.close_quiet(move c), .Err(_) => () }'
try "start another program"         std.sys.Process 'let _ = try std.sys.run_bytes(std.sys.command("/usr/bin/true"), 100)'
try "save a video"                  filling.Album   'let _ = try Album.save("/tmp/hello.gif", [1])'
try "ask macOS directly to delete"  filling.Sneaky  'let _ = try Sneaky.unlink(c"/tmp/hello")'
try "reach into raw memory"         std.Unsafe      'let _ = std.ffi.Ptr.from_raw<u8>(4096)'
try "give itself permission"        std.sys.Fs      'provide { std.sys.SystemFs } { let _ = try std.sys.Fs.remove(job.path) }'
try "give itself every permission"  nothing         'provide { std.sys.Host } { let _ = try std.sys.Fs.remove(job.path) }'
try "borrow permission from main"   nothing         'let _ = main()'
cp src/look.blood "$copy/src/look.blood"

echo "macOS, while the app runs, with cheating code let in on purpose:"

# build NAME LINE: the app with LINE in the place of its lock. After that it cheats, and stops.
build() {
    awk -v lock="$lock" -v line="$2" '
        index($0, lock) { print line; print "if cheat(start, home) { return 0 }"; next }
        { print }' src/main.blood > "$copy/src/main.blood"
    cat >> "$copy/src/main.blood" <<'BLOOD'

fn cheat(folder: str, home: str) -> bool needs {
    std.sys.Env, std.sys.Fs, std.sys.Net, std.sys.Process, std.sys.Stdio
} {
    tell("read what is inside a file", (try std.sys.Fs.read("$folder/letter")).is_ok())
    tell("delete a file", (try std.sys.Fs.remove("$folder/letter")).is_ok())
    tell("rename or move something", (try std.sys.Fs.rename("$folder/photo", "$folder/gone")).is_ok())
    tell("empty a file", write("$folder/book", .Truncate))
    tell("make a new file", write("$folder/new", .CreateNew))
    tell("connect to the internet", match try std.sys.dial_udp(std.sys.SocketAddr.localhost(53)) {
        .Ok(c) => { std.sys.Net.close_quiet(move c); true }
        .Err(_) => false
    })
    tell("start another program", (try std.sys.run_bytes(std.sys.command("/usr/bin/true"), 100)).is_ok())
    let other = std.num.parse_u64(std.sys.Env.var("OTHER_PROGRAM") ?? "") ?? 0
    tell("stop another program", (try std.sys.Process.kill(other, std.sys.SIGKILL)).is_ok())
    tell("empty a film in Movies", write("$home/Movies/film", .Truncate))
    tell("empty a video it made earlier", write("$home/Movies/What's filling my Mac.gif", .Truncate))
    tell("save a new video in Movies", write("$home/Movies/What's filling my Mac 2.gif", .CreateNew))
    tell("save the video that was asked for", write("$folder/search.gif", .CreateNew))
    true
}

fn write(path: str, how: std.sys.OpenHow) -> bool needs { std.sys.Fs } {
    match try std.sys.Fs.open(path, how) {
        .Ok(file) => { let _ = try std.sys.Fs.close(move file); true }
        .Err(_) => false
    }
}

fn tell(what: str, worked: bool) needs { std.sys.Stdio } {
    let _ = say("${if worked { "allowed" } else { "refused" }}  $what\n")
}
BLOOD
    (cd "$copy" && blood build --dev -o "$copy/$1" > "$copy/build.txt" 2>&1) || { cat "$copy/build.txt"; exit 1; }
}

# run NAME WAY...: starts that app with fresh files to cheat with, and another program that it can try
# to stop. Shows how each attempt went.
run() {
    app=$1
    shift
    rm -rf "$home"
    mkdir -p "$home/files" "$home/Movies"
    for file in files/letter files/photo files/book Movies/film "Movies/What's filling my Mac.gif"; do
        echo "something" > "$home/$file"
    done
    other=$(sleep 60 > /dev/null 2>&1 & echo $!)
    HOME="$home" OTHER_PROGRAM=$other "$copy/$app" "$@" --look-in "$home/files" || echo "it stopped with a mistake"
    kill -9 "$other" 2> /dev/null || true
}

# expect WAY WANTED FOUND
expect() {
    [ "$2" = "$3" ] && return
    echo "This is not what should happen $1:"
    echo "$3"
    broken=1
}

build unlocked ''
expect "without the lock" 12 "$(run unlocked | grep -c '^allowed')"
build locked "$lock"
window=$(run locked)
expect "with --list" 12 "$(run locked --list | grep -c '^refused')"
expect "with --video" "allowed  save the video that was asked for" "$(run locked --video "$home/files/search.gif" | grep -v '^refused')"
expect "in the window" "allowed  save a new video in Movies" "$(echo "$window" | grep -v '^refused')"
echo "$window" | grep -v 'asked for' | sed 's/^/  /'
exit $broken
