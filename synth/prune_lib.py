"""Remove low-power isolation, probe and scan cells from a Sky130 Liberty file.

Older Yosys versions have no "abc -dont_use", and would otherwise pick
isolation cells as ordinary gates.
Usage: prune_lib.py in.lib out.lib
"""
import re
import sys

SKIP = re.compile(r'^\s*cell\s*\(\s*"?\w*__(lpflow|probe|s?edf|sdf)')

with open(sys.argv[1]) as src, open(sys.argv[2], "w") as dst:
    depth = 0          # brace depth inside a cell being skipped
    skipping = False
    for line in src:
        if not skipping and SKIP.match(line):
            skipping, depth = True, 0
        if skipping:
            depth += line.count("{") - line.count("}")
            if depth == 0:
                skipping = False
            continue
        dst.write(line)
