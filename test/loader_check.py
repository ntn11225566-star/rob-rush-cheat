import subprocess, sys, os, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
LUAU = r"C:\Users\Rafi\AppData\Local\Temp\opencode\luau\luau\luau.exe"

src = (ROOT / "loader.lua").read_text(encoding="utf-8")
test = (ROOT / "test" / "loader_check.lua").read_text(encoding="utf-8")
combo = "local LOADER_SRC = [==[\n" + src + "\n]==]\n" + test
out = ROOT / "test" / "loader_combined.lua"
out.write_text(combo, encoding="utf-8")

r = subprocess.run([LUAU, str(out)], capture_output=True, text=True, timeout=120)
print(r.stdout.strip())
if r.stderr.strip():
    print(r.stderr.strip())
print("rc:", r.returncode)
sys.exit(r.returncode)
