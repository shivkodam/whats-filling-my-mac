#!/usr/bin/env python3
"""Times this app against other programs that add up the size of a folder.

    ./tools/race.py FOLDER [ROUNDS]

It races whichever of these you have: du (part of macOS), dust, dua, gdu and diskus. Every round runs
all of them in a new random order, so that whatever else your Mac is doing slows them all down alike.
The first run of each is not counted, because it also has to wait for the disk.

"finished in" is how long you wait. "work" is how much of the processor it used, with all cores added
together. Both are the middle value of all rounds.

It takes this app from ~/Applications. To race another copy, put its path in APP:

    APP=path/to/program ./tools/race.py FOLDER
"""
import os
import random
import shutil
import statistics
import subprocess
import sys
import time

APP = "~/Applications/What's Filling My Mac.app/Contents/MacOS/whats-filling-my-mac"

if len(sys.argv) < 2:
    sys.exit(__doc__)
folder = os.path.realpath(os.path.expanduser(sys.argv[1]))
rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 5

racers = {
    "this app": [os.path.expanduser(os.environ.get("APP", APP)), "--list", "--look-in", folder],
    "du": ["du", "-sk", folder],
    "dust": ["dust", "-P", "-d", "0", folder],
    "dua": ["dua", "aggregate", folder],
    # Homebrew calls it gdu-go, because it has another program called gdu.
    "gdu": [shutil.which("gdu-go") or "gdu", "-n", "-p", "-c", "-s", folder],
    "diskus": ["diskus", folder],
}


def run(command):
    before, start = os.times(), time.perf_counter()
    result = subprocess.run(command, capture_output=True, text=True, errors="replace")
    seconds, after = time.perf_counter() - start, os.times()
    work = after.children_user + after.children_system - before.children_user - before.children_system
    return seconds, work, result


# A program that comes back without an answer would look very fast, so it does not take part.
for name, command in list(racers.items()):
    problem = "it is not on this Mac"
    if shutil.which(command[0]):
        result = run(command)[2]
        if result.stdout.strip():
            continue
        problem = "it gave no answer. " + result.stderr.strip()[:200]
    print(f"Without {name}: {problem}")
    del racers[name]

results = {name: [] for name in racers}
for _ in range(rounds):
    for name in random.sample(list(racers), len(racers)):
        results[name].append(run(racers[name])[:2])

middle = {name: [statistics.median(column) for column in zip(*runs)] for name, runs in results.items()}
print(f"{'':10}{'finished in':>12}{'work':>10}")
for name, (seconds, work) in sorted(middle.items(), key=lambda item: item[1]):
    print(f"{name:10}{seconds:10.2f} s{work:8.1f} s")
