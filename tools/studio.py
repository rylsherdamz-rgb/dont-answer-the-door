"""Send the project's Luau files to the place open in Roblox Studio, through Studio's own MCP server.

  python3 tools/studio.py scripts    put src/ into the place
  python3 tools/studio.py map        rebuild the house (tools/build_map.luau)
  python3 tools/studio.py people     dress the characters again (tools/build_people.luau)
"""
import atexit, json, pathlib, subprocess, sys, threading

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLACE = 130341448235401  # Don't Answer the Door; other open places are left alone
MCP = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"
SCRIPTS = [  # file, parent service, folder, class, name
    ("src/shared/Config.luau", "ReplicatedStorage", "DoorGame", "ModuleScript", "Config"),
    ("src/shared/Story.luau", "ReplicatedStorage", "DoorGame", "ModuleScript", "Story"),
    ("src/server/Rigs.luau", "ServerScriptService", "DoorGame", "ModuleScript", "Rigs"),
    ("src/server/Night.luau", "ServerScriptService", "DoorGame", "Script", "Night"),
    ("src/client/Hands.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Hands"),
    ("src/client/Motion.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Motion"),
    ("src/client/Voice.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Voice"),
    ("src/client/Faces.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Faces"),
    ("src/client/Hiding.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Hiding"),
    ("src/client/Endings.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Endings"),
    ("src/client/Guide.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Guide"),
    ("src/client/Latch.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Latch"),
    ("src/client/Tutorial.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Tutorial"),
    ("src/client/Extras.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "ModuleScript", "Extras"),
    ("src/client/Client.luau", "StarterPlayer.StarterPlayerScripts", "DoorGame", "LocalScript", "Client"),
]


class Studio:
    def __init__(self):
        self.p = subprocess.Popen([MCP], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        self.t = threading.Timer(90, self.p.kill)
        self.t.daemon = True  # an error ends the program at once
        atexit.register(self.p.kill)
        self.t.start()
        self.n = 0
        self.rpc("initialize", {"protocolVersion": "2024-11-05", "capabilities": {}, "clientInfo": {"name": "door-game", "version": "1"}})
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.rpc("tools/list", {})
        found = json.loads(self.tool("list_roblox_studios", {}))["studios"]
        found = [s for s in found if s.get("placeId") == PLACE and s.get("responsive", True)]
        if len(found) != 1:
            sys.exit(f"Expected Don't Answer the Door open in one Studio window, found {len(found)}")
        self.id = found[0]["id"]

    def send(self, m):
        self.p.stdin.write(json.dumps(m) + "\n")
        self.p.stdin.flush()

    def rpc(self, method, params):
        self.n += 1
        self.send({"jsonrpc": "2.0", "id": self.n, "method": method, "params": params})
        for line in self.p.stdout:
            m = json.loads(line)
            if m.get("id") == self.n and "method" not in m:
                if "error" in m:
                    sys.exit(m["error"])
                return m["result"]
        sys.exit("Studio closed the connection")

    def tool(self, name, args):
        r = self.rpc("tools/call", {"name": name, "arguments": args})
        text = "\n".join(c.get("text", "") for c in r["content"])
        if r.get("isError"):
            sys.exit(text)
        return text

    def luau(self, code):
        return self.tool("execute_luau", {"studio_id": self.id, "datamodel_type": "Edit", "code": code})

    def close(self):
        self.t.cancel()
        self.p.kill()


def quote(s):
    eq = "=" * 6
    assert f"]{eq}]" not in s
    return f"[{eq}[\n{s}]{eq}]"


def main():
    s = Studio()
    if sys.argv[1] in ("map", "people"):
        print(s.luau((ROOT / f"tools/build_{sys.argv[1]}.luau").read_text()))
    else:
        for path, service, folder, cls, name in SCRIPTS:
            src = (ROOT / path).read_text()
            print(path, s.luau(f"""
local at = game
for part in string.gmatch("{service}", "[^.]+") do at = at:FindFirstChild(part) or at:GetService(part) end
local f = at:FindFirstChild("{folder}") or Instance.new("Folder")
f.Name, f.Parent = "{folder}", at
local x = f:FindFirstChild("{name}") or Instance.new("{cls}")
x.Name = "{name}"
x.Source = {quote(src)}
x.Parent = f
return #x.Source"""))
    s.close()


if __name__ == "__main__":
    main()
