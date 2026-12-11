import os, sys, subprocess

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
DIST = os.path.join(ROOT, "dist")

ORDER = [
    "00_globals.lua",
    "05_config.lua",
    "10_ui.lua",
    "15_net.lua",
    "16_persist.lua",
    "18_gun.lua",
    "20_esp.lua",
    "30_combat.lua",
    "40_vehicle.lua",
    "50_player.lua",
    "60_misc.lua",
    "70_main.lua",
]

banner = """--[[
    ROB RUSH - external cheat hub
    loadstring(game:HttpGet("https://raw.githubusercontent.com/ntn11225566-star/rob-rush-cheat/main/RobRush.lua"))()
    ui: rayfield gen2 (https://sirius.menu/gen2)
    insert or rayfield's menu key = toggle, end = unload
]]

"""

parts = []
for name in ORDER:
    path = os.path.join(SRC, name)
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()
    parts.append("-- ==== " + name + " " + "=" * (72 - len(name)) + "\n" + text)

os.makedirs(DIST, exist_ok=True)
out = os.path.join(DIST, "RobRush.lua")
with open(out, "w", encoding="utf-8", newline="\n") as f:
    f.write(banner + "\n".join(parts))

print("wrote", out, os.path.getsize(out), "bytes")

compiler = sys.argv[1] if len(sys.argv) > 1 else None
if compiler:
    r = subprocess.run([compiler, "--only-parse", out], capture_output=True, text=True)
    print(r.stdout.strip())
    print(r.stderr.strip())
    print("parse rc:", r.returncode)
