"""Prints what the tests cover and how well; also writes report.md next to the results."""
import json
import os
import sys

MINIMUM_LINES = 90  # percent; the check fails below it
out = sys.argv[1]
root = os.path.realpath(".") + "/Sources/"

files = {}
for item in json.load(open(f"{out}/coverage.json"))["data"][0]["files"]:
    name = os.path.realpath(item["filename"])
    if name.startswith(root):
        files[name[len(root):]] = item["summary"]
mutants = []
if os.path.exists(f"{out}/mutants.json"):
    mutants = json.load(open(f"{out}/mutants.json"))

AREAS = [("GitHub requests", "Core/GitHub/"), ("README reading", "Core/Readme/"), ("Data and storage", "Core/"),
         ("Project page", "UI/Project/"), ("Lists and tiles", ("UI/RepoGrid/", "UI/Discover/", "UI/Saved/")),
         ("Other interface", "UI/"), ("Window and host", "App/")]


def area(name):
    return next(title for title, start in AREAS if name.startswith(start))


def percent(part, whole):
    return f"{100 * part / whole:.1f}%" if whole else "–"


def row(title, names):
    lines = [files[n]["lines"] for n in names]
    functions = [files[n]["functions"] for n in names]
    covered, count = sum(x["covered"] for x in lines), sum(x["count"] for x in lines)
    found = [m for m in mutants if m["file"] in names]
    caught = sum(m["caught"] for m in found)
    return [title, f"{covered}/{count}", percent(covered, count),
            percent(sum(x["covered"] for x in functions), sum(x["count"] for x in functions)),
            f"{caught}/{len(found)}" if found else "–", percent(caught, len(found))]


head = ["Area", "Lines", "Lines %", "Functions %", "Faults caught", "Caught %"]
rows = [row(title, [n for n in files if area(n) == title]) for title, _ in AREAS] + [row("Total", list(files))]
report = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)] + ["| " + " | ".join(r) + " |" for r in rows]

widths = [max(len(r[i]) for r in [head] + rows) for i in range(len(head))]
for r in [head] + rows:
    print("  ".join(cell.ljust(w) if i == 0 else cell.rjust(w) for i, (cell, w) in enumerate(zip(r, widths))))

gaps = sorted((n for n in files if files[n]["lines"]["percent"] < 100), key=lambda n: files[n]["lines"]["percent"])
notes = ["", "Not measured: Sources/App/main.swift (starts the app), scripts/."]
if gaps:
    notes += ["", "Files with untested lines:"]
    notes += [f"- {n}: {files[n]['lines']['percent']:.1f}%" for n in gaps]
missed = [m for m in mutants if not m["caught"]]
if missed:
    notes += ["", "Faults the tests did not notice:"]
    notes += [f"- {m['file']}:{m['line']} `{m['before']}` → `{m['after']}`" for m in missed]
if not mutants:
    notes += ["", "Run scripts/test.sh --quality to see how many deliberate faults the tests catch."]
print("\n".join(notes))
open(f"{out}/report.md", "w").write("\n".join(["## Tests", ""] + report + notes) + "\n")

lines = [f["lines"] for f in files.values()]
total = 100 * sum(x["covered"] for x in lines) / sum(x["count"] for x in lines)
if total < MINIMUM_LINES:
    sys.exit(f"Coverage {total:.1f}% is below {MINIMUM_LINES}%")
