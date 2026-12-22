#!/usr/bin/env bash
# Usage: scripts/check.sh [file]
# With a file: syntax check only. Without: the whole addon, tests and lint warnings.
# Fails on broken syntax, missing files or failing tests. Lint warnings are shown but do not fail.
cd "$(dirname "$0")/.." || exit 1
fail=0

# XML must parse, and so must the Lua inside its <Scripts> handlers.
check_xml() {
	python3 - "$1" <<'PY'
import subprocess, sys, xml.dom.minidom
path, bad = sys.argv[1], False
try:
    doc = xml.dom.minidom.parse(path)
except Exception as e:
    sys.exit(f"{path}: {e}")
for scripts in doc.getElementsByTagName("Scripts"):
    for h in scripts.childNodes:
        code = "".join(c.data for c in h.childNodes if c.nodeType in (c.TEXT_NODE, c.CDATA_SECTION_NODE))
        r = subprocess.run(["luac5.1", "-p", "-"], input=code, capture_output=True, text=True)
        if r.returncode:
            bad = True
            print(f"{path}: <{h.nodeName}> {r.stderr.strip()}")
sys.exit(bad)
PY
}

syntax() {
	case "$1" in
		# luac 5.1 rejects a UTF-8 byte-order mark, so strip it first.
		*.lua) sed '1s/^\xEF\xBB\xBF//' "$1" | luac5.1 -p - 2>&1 | sed "s|^luac5.1: stdin|$1|" | grep . && fail=1 ;;
		*.xml) check_xml "$1" || fail=1 ;;
	esac
}

if [ $# -gt 0 ]; then
	syntax "$1"
	exit $fail
fi

while IFS= read -r -d '' f; do syntax "$f"; done < <(find EasyRollTracker -name '*.lua' -print0 -o -name '*.xml' -print0)

# Every file named in a .toc or XML include must exist, or WoW silently skips it.
python3 - <<'PY' || fail=1
import pathlib, re, sys
root, missing = pathlib.Path("EasyRollTracker"), []
def need(src, name):
    if not (src.parent / name.strip().replace("\\", "/")).is_file():
        missing.append(f"{src}: missing file {name.strip()}")
for toc in root.glob("*.toc"):
    for line in toc.read_text("utf-8-sig").splitlines():
        if line.strip() and not line.startswith("#"):
            need(toc, line)
for xml in root.rglob("*.xml"):
    text = re.sub(r"<!--.*?-->", "", xml.read_text("utf-8-sig"), flags=re.S)
    for name in re.findall(r'<(?:Script|Include)\s[^>]*?file="([^"]+)"', text):
        need(xml, name)
print("\n".join(missing), end="\n" if missing else "")
sys.exit(bool(missing))
PY

for t in tests/*_test.lua; do
	lua5.1 "$t" || fail=1
done

luacheck EasyRollTracker --no-color --quiet
[ $? -ge 2 ] && fail=1
[ $fail -eq 0 ] && echo "check: OK" || echo "check: FAILED"
exit $fail
