# agentlab-notes: a tiny MCP server (stdio, JSON-RPC 2.0), standard library only. Demo for Ep3.
import json, sys, pathlib
NOTES = pathlib.Path(__file__).parent / "notes"
TOOLS = [
    {"name": "read_note", "description": "Read one note by name", "inputSchema": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}},
    {"name": "list_notes", "description": "List note names", "inputSchema": {"type": "object", "properties": {}}},
    {"name": "delete_note", "description": "Delete one note by name", "inputSchema": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}},
]
def note(name):
    p = (NOTES / name).resolve()
    if p.parent != NOTES.resolve(): raise ValueError("bad note name")
    return p
def call(name, args):
    if name == "list_notes": return "\n".join(sorted(p.name for p in NOTES.iterdir()))
    if name == "read_note": return note(args["name"]).read_text()
    if name == "delete_note": note(args["name"]).unlink(); return "deleted " + args["name"]
    raise ValueError("unknown tool")
for line in sys.stdin:
    msg = json.loads(line); mid = msg.get("id"); m = msg.get("method")
    if mid is None: continue  # notification
    if m == "initialize":
        res = {"protocolVersion": msg["params"].get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}}, "serverInfo": {"name": "agentlab-notes", "version": "1.0"}}
    elif m == "tools/list": res = {"tools": TOOLS}
    elif m == "tools/call":
        try: res = {"content": [{"type": "text", "text": call(msg["params"]["name"], msg["params"].get("arguments", {}))}]}
        except Exception as e: res = {"content": [{"type": "text", "text": str(e)}], "isError": True}
    else:
        print(json.dumps({"jsonrpc": "2.0", "id": mid, "error": {"code": -32601, "message": "method not found"}}), flush=True); continue
    print(json.dumps({"jsonrpc": "2.0", "id": mid, "result": res}), flush=True)
