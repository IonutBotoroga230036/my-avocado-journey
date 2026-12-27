"""Finds every text in the game and keeps the files in assets/lang up to date.
python update_languages.py            adds new texts to every language, and says what is missing
python update_languages.py uk         starts a new language, here Ukrainian

A language is one .po file. Open it in any text editor, or in Poedit (free). msgid is the English
text, msgstr is yours. What stands in { } is a key, a button or his name: keep it as it is.
A text that is missing simply stays English. For a new language, also add its name to LANGUAGES
in scripts/game/ui.gd and the file to Project Settings > Localization > Translations."""
import ast, glob, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); LANG = os.path.join(ROOT, "assets", "lang")
SKIP = {"NAMES", "SHOP_LINE_"}  # not for translating
ONLY_FOR_US = {"Test rooms"}  # only in test builds, no player ever sees it


def story():
    """All constants in story.gd, with their names."""
    text = open(os.path.join(ROOT, "scripts/game/story.gd"), encoding="utf-8").read()
    text = "\n".join(re.sub(r'^((?:[^"#]|"(?:[^"\\]|\\.)*")*)#.*$', r"\1", l) for l in text.split("\n"))
    for m in re.finditer(r"^const (\w+) := ", text, re.M):
        name = m.group(1); rest = text[m.end():]; depth = 0; quote = False; i = 0
        while i < len(rest):
            c = rest[i]
            if quote: quote = not (c == '"' and rest[i - 1] != "\\")
            elif c == '"': quote = True
            elif c in "[{(": depth += 1
            elif c in "]})": depth -= 1
            elif c == "\n" and depth == 0: break
            i += 1
        try: value = ast.literal_eval(rest[:i].strip())
        except Exception: continue
        if name in SKIP: continue
        yield name, value


def words(name, v):
    if isinstance(v, str): yield v
    elif name == "CHAPTERS": yield from (c["name"] for c in v)
    elif name == "RECEIPT": yield from (r[1] for r in v)
    elif name == "TITLES": yield from (t for r in v for t in r[:2])
    elif isinstance(v, dict): yield from (t for x in v.values() for t in words(name, x))
    elif isinstance(v, (list, tuple)): yield from (t for x in v for t in words(name, x))


def everything():
    """{text: where it comes from}, in the order of the game."""
    all = {}
    def add(t, where):
        if t.strip() and re.search("[A-Za-z]", re.sub("%s", "", t)) and not t.startswith("res://") and t not in ONLY_FOR_US: all.setdefault(t, where)
    for name, v in story():
        for t in words(name, v): add(t, "story.gd " + name)
    s = open(os.path.join(ROOT, "scripts/player/sticker.gd"), encoding="utf-8").read()
    for look, line in re.findall(r'^\t"(\w+)": (\{.*\}),$', s, re.M):
        for key in ("top", "bottom", "where"): add(re.search(r'"%s": "([^"]*)"' % key, line).group(1), "sticker.gd %s, %s" % (look, "hint" if key == "where" else key + " of the sticker, short!"))
    menu = open(os.path.join(ROOT, "scripts/game/menu_ui.gd"), encoding="utf-8").read()
    for t in re.findall(r'(?:_button|_title|_name|_slider|_toggle|_choice)\(\w+, "([^"]+)"', menu) + re.findall(r'"([^"]+)" if Game\.overripe else "([^"]+)"', menu) + re.findall(r'tr\("([^"]+)"\)', menu) + re.findall(r'\["([A-Z][\w ]+)", "([A-Z][\w ]+)"(?:, "([A-Z][\w ]+)")?\]', menu):
        for one in ([t] if isinstance(t, str) else t): add(one, "menu_ui.gd")
    for path in glob.glob(os.path.join(ROOT, "scripts/**/*.gd"), recursive=True):
        for t in re.findall(r'\btr\("([^"]+)"\)', open(path, encoding="utf-8").read()): add(t, os.path.basename(path))
    show = open(os.path.join(ROOT, "scripts/game/ripe_test.gd"), encoding="utf-8").read(); show = show[show.index("const SHOWS"):]; show = show[:show.index("\n}")]
    for part in re.findall(r'"(?:ask|marks)": \[([^\]]*)\]|"(?:now|late)": ("[^"]*")', show):
        for t in re.findall(r'"([^"]*)"', part[0] or part[1]): add(t, "ripe_test.gd, loading screen, short!")
    keys = open(os.path.join(ROOT, "scripts/game/controls.gd"), encoding="utf-8").read(); keys = keys[keys.index("const LIST"):]; keys = keys[:keys.index("]]")]
    for t in re.findall(r'\["\w+", "([^"]+)"', keys): add(t, "controls.gd, list of keys")
    hud = open(os.path.join(ROOT, "scripts/game/hud.gd"), encoding="utf-8").read(); rows = hud[hud.index("func _draw_help"):]; rows = rows[:rows.index("]]")]
    for t in re.findall(r'\["([^"]+)", "\{', rows): add(t, "hud.gd list of keys")
    return all


def esc(t): return t.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
def read_po(path):
    done = {}; key = None
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            m = re.match(r'^(msgid|msgstr) "(.*)"$', line.rstrip("\n"))
            if not m: continue
            t = m.group(2).replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
            if m.group(1) == "msgid": key = t
            elif key: done[key] = t
    return done


def write_po(code, texts, done):
    path = os.path.join(LANG, code + ".po"); out = ['msgid ""', 'msgstr ""', '"Project-Id-Version: My Avocado Journey\\n"', '"Language: %s\\n"' % code, '"MIME-Version: 1.0\\n"', '"Content-Type: text/plain; charset=UTF-8\\n"', '"Content-Transfer-Encoding: 8bit\\n"', ""]
    for t, where in texts.items(): out += ["#. " + where, 'msgid "%s"' % esc(t), 'msgstr "%s"' % esc(done.get(t, "")), ""]
    os.makedirs(LANG, exist_ok=True); open(path, "w", encoding="utf-8", newline="\n").write("\n".join(out))


if __name__ == "__main__":
    texts = everything()
    codes = [os.path.splitext(os.path.basename(p))[0] for p in glob.glob(os.path.join(LANG, "*.po"))] + sys.argv[1:]
    print(len(texts), "texts")
    for code in sorted(set(codes)):
        done = read_po(os.path.join(LANG, code + ".po")); write_po(code, texts, done)
        missing = [t for t in texts if not done.get(t)]; gone = [t for t in done if t and t not in texts]
        broken = [t for t in texts if done.get(t) and sorted(re.findall(r"\{\w+\}", t)) != sorted(re.findall(r"\{\w+\}", done[t]))]
        print("%-6s %d missing, %d no longer used%s" % (code, len(missing), len(gone), ", check the { } in: " + " / ".join(broken) if broken else ""))
        for t in missing[:5]: print("       ", t)
