"""Breaks the code in one place at a time and checks that the tests notice.

Coverage tells which lines ran; this tells whether anybody looked at the result.
Called by scripts/test.sh --quality, after the normal tests have passed.
"""
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import threading
import time

out, screens = sys.argv[1:3]
root = os.path.realpath(".")
WORKERS = os.cpu_count() or 4  # the tests mostly wait, so this does not overload the computer
LIMIT = 60  # seconds; a fault that makes the tests hang counts as noticed

SWAPS = [
    (r" < ", [" >= ", " <= "]), (r" > ", [" <= ", " >= "]), (r" <= ", [" > ", " < "]), (r" >= ", [" < ", " > "]),
    (r" == ", [" != "]), (r" != ", [" == "]), (r" && ", [" || "]), (r" \|\| ", [" && "]),
    (r" \* ", [" / "]), (r" \+ ", [" - "]), (r" - ", [" + "]),
    (r"\btrue\b", ["false"]), (r"\bfalse\b", ["true"]), (r"(?<=[ ({])!(?=[\w(])", [""]),
]
NUMBER = r"(?<![\w.#])\d[\d_]*(?![\w.])"
# Lines that do something on their own can be left out entirely.
STATEMENT = r"^\s+(?:try\? |try )?(?:self\??\.)?[a-z]\w*(?:\??\.\w+)*(?:\([^{]*\)| = [^{]+)(?: //.*)?$"
MODIFIER = r"^\s+\.(?:help|disabled|accessibility\w+|id|keyboardShortcut|environmentObject|task|onTapGesture)\b.*\)$|^\s+\.task \{.*\}$"
LOOKS = r"\.(?:font|frame|padding|opacity|lineSpacing|lineLimit)\(|spacing:|Radius|duration|lineWidth|static let \w+(?:: CGFloat)? = (?:Color|\d)"


def shield(line):
    """Hides strings, regular expressions and comments, which the swaps must not touch."""
    def blank(match):
        return "\0" * len(match.group())
    line = re.sub(r"#/.*?/#", blank, line)
    line = re.sub(r'"(?:\\.|[^"\\])*"', blank, line)
    return re.sub(r"//.*", blank, line)


def faults():
    for folder, _, names in sorted(os.walk("Sources")):
        for name in sorted(names):
            path = os.path.join(folder, name)
            if not name.endswith(".swift") or name == "main.swift":
                continue
            lines = open(path).read().split("\n")
            is_ui = path.startswith("Sources/UI")
            for i, line in enumerate(lines):
                bare = shield(line)
                if is_ui and re.search(LOOKS, bare) and " ? " not in bare:
                    continue
                edits = []
                for pattern, replacements in SWAPS:
                    for m in re.finditer(pattern, bare):
                        edits += [line[:m.start()] + r + line[m.end():] for r in replacements]
                if not is_ui:
                    for m in re.finditer(NUMBER, bare):
                        edits.append(line[:m.start()] + str(int(m.group().replace("_", "")) + 1) + line[m.end():])
                if re.match(MODIFIER if is_ui else STATEMENT, bare) and not re.match(r"\s*(?:let|var|return|case)\b", bare):
                    edits.append("")
                for edit in edits:
                    yield {"file": path[len("Sources/"):], "line": i + 1, "before": line.strip(),
                           "after": edit.strip() or "(removed)", "text": "\n".join(lines[:i] + [edit] + lines[i + 1:])}


class Worker:
    """A private copy of the sources, the build and the test app."""

    def __init__(self, number):
        self.dir = f"{out}/mutants/{number}"
        shutil.rmtree(self.dir, ignore_errors=True)
        os.makedirs(self.dir + "/objects")
        shutil.copytree("Sources", self.dir + "/Sources")
        subprocess.run(["cp", "-Rc", f"{out}/Tests.app", f"{out}/fixture.dylib", self.dir], check=True)
        self.sources = [os.path.join(d, n) for d, _, ns in sorted(os.walk(self.dir + "/Sources")) for n in sorted(ns)
                        if n.endswith(".swift") and n != "main.swift"]
        files = {s: {k: f"{self.dir}/objects/{i}.{e}" for k, e in
                     [("object", "o"), ("swift-dependencies", "swiftdeps"), ("swiftmodule", "partial.swiftmodule")]}
                 for i, s in enumerate(self.sources)}
        files[""] = {"swift-dependencies": f"{self.dir}/objects/all.swiftdeps"}
        json.dump(files, open(self.dir + "/map.json", "w"))
        if not self.build():
            sys.exit("The unchanged code does not build")

    def build(self):
        return subprocess.run(
            ["swiftc", "-swift-version", "5", "-target", platform.machine() + "-apple-macosx14.0", "-suppress-warnings",
             "-Onone", "-enable-testing", "-incremental", "-j2", "-output-file-map", self.dir + "/map.json",
             "-emit-library", "-module-name", "Mashinarium", "-o", self.dir + "/libMashinarium.dylib",
             "-Xlinker", "-install_name", "-Xlinker", "@rpath/libMashinarium.dylib"] + self.sources,
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0

    def passes(self, group):
        home = self.dir + "/mashinarium-test-home"
        os.makedirs(home, exist_ok=True)
        env = dict(os.environ, CFFIXED_USER_HOME=home, MASHINARIUM_ROOT=root, TZ="UTC")
        tests = subprocess.Popen(
            [self.dir + "/Tests.app/Contents/MacOS/Tests", "--no-parallel", group, screens,
             "-AppleLanguages", "(en)", "-AppleLocale", "en_US"],
            env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, errors="replace")
        watchdog = threading.Timer(LIMIT, tests.kill)
        watchdog.start()
        try:
            finished = False
            for line in tests.stdout:
                finished = finished or "Test run with" in line
                if "recorded an issue" in line:  # one failure is enough
                    tests.kill()
            return tests.wait() == 0 and finished
        finally:
            watchdog.cancel()

    def check(self, fault):
        """None when the fault does not even compile, otherwise whether the tests noticed it."""
        path = f"{self.dir}/Sources/{fault['file']}"
        original = open(path).read()
        try:
            open(path, "w").write(fault["text"])
            if not self.build():
                return None
            first, second = ("--filter", "--skip") if fault["file"].startswith("UI/") else ("--skip", "--filter")
            return not (self.passes(first) and self.passes(second))
        finally:
            open(path, "w").write(original)


queue = list(faults())
if os.environ.get("MUTATE_ONLY"):
    queue = [f for f in queue if re.search(os.environ["MUTATE_ONLY"], f["file"])]
total, results, false_alarms = len(queue), [], []
queue.reverse()
lock = threading.Lock()
start = time.time()


def work(number):
    worker = Worker(number)
    while True:
        with lock:
            if not queue:
                break
            fault = queue.pop()
        caught = worker.check(fault)
        with lock:
            if caught is not None:
                results.append({k: fault[k] for k in ("file", "line", "before", "after")} | {"caught": caught})
            done = total - len(queue)
            if done % 25 == 0:
                print(f"  {done}/{total} faults tried, {time.time() - start:.0f} s", flush=True)
    # The unchanged code must still pass under the same load; otherwise "caught" would mean nothing.
    if not (worker.build() and worker.passes("--skip") and worker.passes("--filter")):
        false_alarms.append(number)


print(f"Trying {total} deliberate faults with {WORKERS} workers")
threads = [threading.Thread(target=work, args=(n,)) for n in range(WORKERS)]
[t.start() for t in threads]
[t.join() for t in threads]
if false_alarms:
    print(f"Warning: the unchanged code failed in {len(false_alarms)} of {WORKERS} control runs, so the numbers may be too good")
json.dump(sorted(results, key=lambda r: (r["file"], r["line"])), open(f"{out}/mutants.json", "w"), indent=1)
shutil.rmtree(f"{out}/mutants", ignore_errors=True)
print(f"Done in {time.time() - start:.0f} s")
