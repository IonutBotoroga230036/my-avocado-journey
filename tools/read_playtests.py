"""Turns the notes of test players into one overview.

    python tools/read_playtests.py <folder or my_avocado_notes.zip> [more of them...]

Every evening somebody plays, the game writes a table (log.csv) and pictures (note_01.jpg). On Windows
they are in %APPDATA%/Godot/app_userdata/My Avocado Journey/playtests, or behind Settings > Show my notes.
Put everything you get into one folder, one folder per person, and start this. It prints how long every
part took and what people wrote, and saves the same as playtests.csv. With matplotlib installed it also
draws a map of every chapter: where they spent their time, where they lost, and where they wrote a note."""
import csv, io, os, sys, zipfile, json
from collections import defaultdict
from statistics import median


def evenings(path):
    """Every log.csv in a folder or a zip, with the name of the person (the first folder, or the zip)."""
    if path.lower().endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            for n in z.namelist():
                if n.endswith("log.csv"): yield os.path.splitext(os.path.basename(path))[0], os.path.dirname(n) or "evening", io.StringIO(z.read(n).decode("utf-8", "replace"))
        return
    for folder, _, files in os.walk(path):
        for f in files:
            full = os.path.join(folder, f)
            if f == "log.csv":
                who = os.path.relpath(folder, path).split(os.sep)[0]
                yield who, os.path.basename(folder), open(full, encoding="utf-8", errors="replace")
            elif f.lower().endswith(".zip"): yield from evenings(full)


def number(x):
    try: return float(x)
    except (TypeError, ValueError): return 0.0


def read(paths):
    lines = []
    for p in paths:
        for who, evening, f in evenings(p):
            with f:
                for row in csv.DictReader(f): row["who"], row["evening"] = who, evening; lines.append(row)
    return lines


def parts(lines):
    """How long from one checkpoint to the next, without breaks: {part: {person: minutes}}."""
    took = defaultdict(dict); last = {}
    for r in lines:
        key = (r["who"], r["evening"])
        if r["event"] in ("chapter", "checkpoint", "finished", "closed the window"):
            if key in last:
                name, since = last[key]; gone = number(r["second"]) - since
                if gone > 5: took[name][r["who"]] = took[name].get(r["who"], 0) + gone / 60
            chapter = r["chapter"] or "0"; spot = r["detail"] if r["event"] == "checkpoint" else ("%s.0" % chapter if r["event"] == "chapter" and "from 0" in r["detail"] else (last[key][0] if key in last else "%s.0" % chapter))
            if r["event"] == "finished": spot = "%s end" % chapter
            last[key] = (spot, number(r["second"]))
    return took


LOST = ("went brown", "caught by the cat", "eaten by the hamster", "sucked in", "bread bin", "rain gutter")


def main():
    if len(sys.argv) < 2: print(__doc__); return
    lines = read(sys.argv[1:])
    if not lines: print("No log.csv in there."); return
    people = sorted({r["who"] for r in lines}); print("%d people, %d evenings, %d lines\n" % (len(people), len({(r["who"], r["evening"]) for r in lines}), len(lines)))
    out = [["part", "median minutes"] + people]
    print("MINUTES FROM ONE CHECKPOINT TO THE NEXT (chapter.checkpoint)"); print("%-8s %7s  %s" % ("part", "median", "  ".join("%8s" % p[:8] for p in people)))
    for part, by in sorted(parts(lines).items()):
        print("%-8s %7.1f  %s" % (part, median(by.values()), "  ".join("%8.1f" % by[p] if p in by else "       -" for p in people))); out.append([part, round(median(by.values()), 1)] + [round(by[p], 1) if p in by else "" for p in people])
    for title, events in (("HOW OFTEN THEY LOST", LOST), ("HINTS THEY NEEDED MORE THAN ONCE", ("hint",))):
        count = defaultdict(int)
        for r in lines:
            if r["event"] in events: count[(r["chapter"], r["detail"] or r["event"])] += 1
        rows = sorted(((n, k) for k, n in count.items() if n > (0 if len(events) > 1 else len(people))), reverse=True)[:12]
        if rows: print("\n" + title); out += [[], [title]]
        for n, (chapter, what) in rows: print("%4d x  chapter %s: %s" % (n, chapter, what)); out.append([n, "chapter " + chapter, what])
    notes = [r for r in lines if r["event"] == "note"]
    if notes: print("\nWHAT THEY WROTE"); out += [[], ["note", "kind", "chapter", "minute", "words", "picture", "x", "y", "z"]]
    for r in notes:
        kind, words, picture = (r["detail"].split(" | ") + ["", ""])[:3]; print("%-10s chapter %s, minute %.1f, %s: %s  (%s/%s)" % (r["who"][:10], r["chapter"], number(r["played"]) / 60, kind, words or "-", r["evening"], picture)); out.append([r["who"], kind, r["chapter"], round(number(r["played"]) / 60, 1), words, r["evening"] + "/" + picture, r["x"], r["y"], r["z"]])
    with open("playtests.csv", "w", newline="", encoding="utf-8-sig") as f: csv.writer(f).writerows(out)
    print("\nSaved as playtests.csv")
    try: import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    except ImportError: print("(pip install matplotlib, and there will be maps, too)"); return
    for chapter in sorted({r["chapter"] for r in lines if r["event"] == "here"}):
        fig, ax = plt.subplots(figsize=(10, 7)); side = chapter == "7"  # the last one is seen from the side
        for event, look in (("here", dict(s=70, c="#5b9a34", alpha=.22, label="10 seconds", linewidths=0)), ("lost", dict(s=90, c="#c0392b", marker="X", label="lost")), ("note", dict(s=110, c="#e6a21a", marker="*", label="note"))):
            spots = [r for r in lines if r["chapter"] == chapter and (r["event"] == event or event == "lost" and r["event"] in LOST)]
            if spots: ax.scatter([number(r["x"]) for r in spots], [number(r["y" if side else "z"]) for r in spots], **look)
        if not side: ax.invert_yaxis()
        ax.set_aspect("equal"); ax.set_title("Chapter %s from %s: where the time went" % (chapter, "the side" if side else "above")); ax.legend(loc="upper right"); ax.set_xlabel("x"); ax.set_ylabel("y" if side else "z"); fig.savefig("playtest_map_%s.png" % chapter, dpi=110, bbox_inches="tight"); plt.close(fig); print("Saved a map: playtest_map_%s.png" % chapter)


if __name__ == "__main__": main()
