# Do the tests notice when the mod's code is broken? This makes small changes to the mod's code
# (init.lua, settings.lua and every .lua file under files/), one at a time ("==" turned into
# "~=", "and" into "or", "+ 1" into "+ 2" and so on), and runs the tests on each. A change no
# test notices is printed as SURVIVED: either the change makes no difference (log text, a guard
# against something the stand-in never does), or the tests are missing a check.
#
# Nothing in this folder is touched: it works on a copy of the project in a temporary folder.
# A run of 120 changes takes about five minutes. Needs luajit.
#
# Usage: python dev/test_mutants.py [how many, usual 120] [seed, usual 1]
#        python dev/test_mutants.py --retry <a file with an earlier run's output>
#            tries that run's SURVIVED changes again (after tests were added, say); one whose
#            line has changed since is printed as MOVED
import glob, io, os, random, re, shutil, subprocess, sys, tempfile

mod = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
retry = None
args = sys.argv[1:]
if args and args[0] == "--retry":
    with io.open(args[1], encoding="utf-8") as f:
        retry = f.read()
    args = args[2:]
count = int(args[0]) if len(args) > 0 else 120
seed = int(args[1]) if len(args) > 1 else 1

# (pattern, what it is turned into)
SWAPS = [
    (r"==", "~="), (r"~=", "=="), (r"<=", "<"), (r">=", ">"),
    (r"(?<![<>=~-])<(?![=<])", "<="), (r"(?<![<>=~-])>(?![=>])", ">="),
    (r"\band\b", "or"), (r"\bor\b", "and"), (r"\bnot ", ""),
    (r"\btrue\b", "false"), (r"\bfalse\b", "true"),
    (r"\+ 1\b", "+ 2"), (r"- 1\b", "- 2"), (r"\+ 1\b", "+ 0"), (r"- 1\b", "- 0"),
]


def code_end(line):
    # where the line's comment starts (a "--" with an even number of quotes before it), or its
    # log message: neither is changed
    end = len(line)
    for m in re.finditer(r"--", line):
        before = line[:m.start()]
        if before.count('"') % 2 == 0 and before.count("'") % 2 == 0:
            end = m.start()
            break
    log = line.find("SB.log(")
    return min(end, log) if log >= 0 else end


def read(path):
    with io.open(path, encoding="utf-8", newline="") as f:
        return f.read()


def write(path, text):
    with io.open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)


work = tempfile.mkdtemp(prefix="spellbook_mutants_")
try:
    for name in ["init.lua", "settings.lua", "README.md", "WORKSHOP.md", "workshop.xml", ".gitignore"]:
        shutil.copy(os.path.join(mod, name), os.path.join(work, name))
    for name in ["files", "tests", "docs"]:
        shutil.copytree(os.path.join(mod, name), os.path.join(work, name), ignore=shutil.ignore_patterns("media"))
    os.makedirs(os.path.join(work, "dev"))
    for name in ["workshop_description.lua", "copy_text.lua", "release.ps1", "make_zip.ps1"]:
        shutil.copy(os.path.join(mod, "dev", name), os.path.join(work, "dev", name))
    os.makedirs(os.path.join(work, "dev", "spellbook_dev"))
    shutil.copy(os.path.join(mod, "dev", "spellbook_dev", "test_controls.lua"), os.path.join(work, "dev", "spellbook_dev", "test_controls.lua"))
    os.chdir(work)

    tests = sorted(glob.glob("tests/*.lua"))

    def failing_test():
        for t in tests:
            try:
                r = subprocess.run(["luajit", t], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
            except subprocess.TimeoutExpired:
                return t + " (it didn't end)"
            if r.returncode != 0:
                return t
        return None

    sites = []   # (path, line index, from column, to column, what it is turned into)
    if retry is None:
        for path in ["init.lua", "settings.lua"] + sorted(glob.glob("files/**/*.lua", recursive=True)):
            path = path.replace("\\", "/")
            for i, line in enumerate(read(path).split("\n")):
                end = code_end(line)
                for pat, rep in SWAPS:
                    for m in re.finditer(pat, line[:end]):
                        if line[:m.start()].count('"') % 2 == 0:   # not inside a string
                            sites.append((path, i, m.start(), m.end(), rep, None))
        random.seed(seed)
        random.shuffle(sites)
        print("%d places a change can be made; trying %d (seed %d)" % (len(sites), min(count, len(sites)), seed), flush=True)
        sites = sites[:count]
    else:
        for m in re.finditer(r"^SURVIVED (\S+):(\d+)  \[(.+?) -> (.*?) at col (\d+)\]", retry, re.M):
            path, old, col = m.group(1).replace("\\", "/"), m.group(3), int(m.group(5)) - 1
            sites.append((path, int(m.group(2)) - 1, col, col + len(old), m.group(4), old))
        print("trying %d changes again" % len(sites), flush=True)

    first = failing_test()
    if first:
        sys.exit("the tests have to pass before any change is made: " + first + " fails")
    killed = survived = moved = 0
    for path, i, a, b, rep, expect in sites:
        original = read(path)
        lines = original.split("\n")
        old = lines[i] if i < len(lines) else ""
        if expect is not None and old[a:b] != expect:
            moved += 1
            print("MOVED    %s:%d  [%s -> %s at col %d]" % (path, i + 1, expect, rep, a + 1), flush=True)
            continue
        lines[i] = old[:a] + rep + old[b:]
        write(path, "\n".join(lines))
        caught = failing_test()
        write(path, original)
        if caught:
            killed += 1
            print("noticed  %s:%d by %s" % (path, i + 1, caught.replace("\\", "/")), flush=True)
        else:
            survived += 1
            print("SURVIVED %s:%d  [%s -> %s at col %d]  %s" % (path, i + 1, old[a:b], rep, a + 1, old.strip()[:150]), flush=True)
    print("noticed %d, survived %d%s" % (killed, survived, (", moved %d" % moved) if moved else ""), flush=True)
finally:
    os.chdir(mod)
    shutil.rmtree(work, ignore_errors=True)
