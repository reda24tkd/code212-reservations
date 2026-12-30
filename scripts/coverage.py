#!/usr/bin/env python3
"""Afficher les compteurs JaCoCo LINE et BRANCH des rapports XML fournis."""
import argparse
import xml.etree.ElementTree as ET
from pathlib import Path

p = argparse.ArgumentParser()
p.add_argument("reports", nargs="+", type=Path)
a = p.parse_args()
print("rapport\ttype\tcouvert\tmanqué\t%")
for path in a.reports:
    root = ET.parse(path).getroot()
    for counter in root.findall("counter"):
        c = counter.attrib
        if c["type"] not in ("LINE", "BRANCH"):
            continue
        ok, missed = int(c["covered"]), int(c["missed"])
        total = ok + missed
        print(f"{path}\t{c['type']}\t{ok}\t{missed}\t{100*ok/total if total else 0:.2f}")
