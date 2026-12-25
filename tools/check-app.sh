#!/bin/sh
# Looks inside the finished program for the usual macOS functions that delete, move or rename files,
# start or stop other programs, or go online. None of them should be there. It also checks that the
# program can lock itself, and that it does so before it looks into a folder.
#
# This is a list of names, so it cannot catch everything. A program can also empty a file by opening
# it, for example. That is what the lock is for: see src/lock.blood and tools/try-to-cheat.sh.
#
#   ./tools/check-app.sh PROGRAM
#
# PROGRAM is what ./make-app.sh builds. A quick build (blood build --dev) fails this check, because it
# still contains parts of Blood's window library that the app never uses.
set -eu
program=$1

files='unlink|unlinkat|rmdir|remove|removefile|rename|renameat|renamex_np|renameatx_np|exchangedata|truncate|ftruncate|undelete|copyfile|clonefile'
commands='kill|killpg|fork|vfork|execl|execle|execlp|execv|execve|execvp|execvP|posix_spawn|posix_spawnp|system|popen|syscall|__syscall'
online='socket|connect|connectx|send|sendto|sendmsg|recv|recvfrom|recvmsg|bind|listen|accept|getaddrinfo|gethostbyname|res_query|res_search|res_send'
# The same abilities under the names that Apple's app frameworks give them.
exact='openURL:'
frameworks='removeItem|trashItem|recycleURLs|moveItem|replaceItem|NSTask|NSURLSession|NSURLConnection|ContentsOfURL|NSAppleScript|openApplicationAtURL|launchApplication|LSOpen|CFSocket|CFStreamCreatePair|nw_connection|nw_resolver'
# These get other parts of macOS to do it.
frameworks="$frameworks|DNSService|SecTrust|QLThumbnail|NSUserUnixTask|NSUserScriptTask|SMJobSubmit|SMAppService|DADisk|NSUserDefaults|CFPreferencesSet"

# `nm` lists what the program calls. `strings` would show a name it looks up while running.
found=$(
    nm -u "$program" | sed 's/^ *_//' | grep -xE "$files|$commands|$online" || true
    strings -a "$program" | grep -xE "$files|$commands|$online|$exact" || true
    { nm -u "$program"; strings -a "$program"; } | grep -E "$frameworks" || true
)
if [ -n "$found" ]; then
    echo "This program contains functions it should not have:"
    echo "$found" | sort -u
    exit 1
fi

here=$(cd "$(dirname "$0")" && pwd)
"$program" --list --look-in "$here" | grep -qF "$here" || { echo "This program does not work: it could not list $here."; exit 1; }
# Inside another lock it cannot lock itself. Then it has to stop without looking at anything.
if inside=$(sandbox-exec -p '(version 1)(allow default)(deny network*)' "$program" --list --look-in "$here" 2>/dev/null) || [ -n "$inside" ]; then
    echo "This program looked at the disk without locking itself first."
    exit 1
fi
echo "None of the functions on this script's list are in the program, and it locks itself before it looks."
