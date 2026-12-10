#!/bin/zsh
set -euo pipefail
log=build/test-start.log
mkdir -p build/tmp
fixture=$(mktemp -d "$(pwd)/build/tmp/mds-start.XXXXXX")
trap 'rm -r "$fixture"' EXIT
# Unicode names: NFC and NFD "café" extensions must not crash the live type list (APFS refuses invalid UTF-8 names).
mkdir "$fixture/unicode"
printf 'nfc' > "$fixture/unicode/menu.café"
printf 'nfd' > "$fixture/unicode/"$'carte.cafe\u0301'
# Six folders of files with NFC and NFD "café" extensions, so live ticks see duplicate type names before a folder finishes.
python3 -I -c '
import os, sys
root = sys.argv[1]
for d in range(80):
    p = os.path.join(root, "d%d" % d)
    os.makedirs(p)
    for i in range(1000):
        open(os.path.join(p, "n%d.bin" % i), "wb").write(b"x" * 4096)
    open(os.path.join(p, "c.caf\u00e9"), "wb").write(b"1")
    open(os.path.join(p, "e.cafe\u0301"), "wb").write(b"2")
' "$fixture/unicode"
build/MacDiskStats.app/Contents/MacOS/MacDiskStats --e2e start --scan "$fixture" > "$log" 2>&1
cat "$log"
rg -q '^e2e [1-9][0-9]* passed, 0 failed$' "$log"
for name in 'empty layout is present before scan' 'path bar absent before scan' 'scan sheet is attached at launch' 'cancel keeps empty layout' 'New Scan reopens sheet' 'sheet Scan keeps the same layout' 'progress fill matches 47 percent' 'progress pixels show actual fill' 'progress does not cover scanning text' 'large Size fits with spinner' 'one disk uses one list row' 'Scan is the default button' 'volume icon uses backing scale' 'repeated Cmd-N keeps one sheet' 'Escape closes start sheet' 'Cmd-N with sheet open does not queue another' 'Return starts selected scan' 'live scan of NFC and NFD names does not crash' 'failed scan shows Scan a Disk button' 'Top 100 ids clear at scan start' 'reopen sheet after scan cancellation' 'Choose Folder replaces start sheet' 'Cmd-N cannot queue behind folder picker' 'closing window with sheet open closes window' 'empty state is visible before scan' 'empty state shows after start sheet cancel' 'Rescan Folder menu item absent' 'empty state hides when scan starts'; do
  rg -q "^PASS e2e: bug: $name$" "$log"
done
