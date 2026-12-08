import asyncio
import json
import subprocess
import sys

import websockets

# Focus an existing window of <process>, else run <command...>.
# Usage: pythonw focus-or-launch.py <processName> <command> [args...]
# pythonw: no console window (a hidden one would grab a tile slot).

# 127.0.0.1, not localhost: localhost tries IPv6 ::1 first and stalls ~2s.
URI = "ws://127.0.0.1:6123"


def find_window(node, process):
    if node.get("type") == "window" and node.get("processName", "").lower() == process:
        return node
    for child in node.get("children", []):
        win = find_window(child, process)
        if win:
            return win
    return None


async def focus_existing(process):
    async with websockets.connect(URI) as ws:
        await ws.send("query workspaces")
        data = json.loads(await ws.recv()).get("data") or {}
        workspace, win = next(
            ((ws_, w) for ws_ in data.get("workspaces", [])
             if (w := find_window(ws_, process.lower()))), (None, None))
        if not win:
            return False
        # focus --container-id doesn't switch workspace
        await ws.send(f"command focus --workspace {workspace['name']}")
        await ws.recv()
        # focus alone leaves a minimized window minimized
        if win.get("state", {}).get("type") == "minimized":
            await ws.send(f"command --id {win['id']} toggle-minimized")
            await ws.recv()
        await ws.send(f"command focus --container-id {win['id']}")
        await ws.recv()
        return True


def main():
    process, command = sys.argv[1], sys.argv[2:]
    try:
        found = asyncio.run(focus_existing(process))
    except Exception:
        found = False
    if not found:
        subprocess.Popen(command, creationflags=subprocess.CREATE_NO_WINDOW)


if __name__ == "__main__":
    main()
