# PreToolUse hook: append one line per MCP tool call (time, server, tool, input) to mcp-calls.log.
# Claude Code sends the call as JSON on stdin. The demo used a raw dump; this keeps only the useful fields.
import json, sys, datetime
d = json.load(sys.stdin)
line = {"time": datetime.datetime.now().isoformat(timespec="seconds"), "server": (d.get("mcp_server") or {}).get("name"),
        "tool": d.get("tool_name"), "input": d.get("tool_input")}
with open("mcp-calls.log", "a", encoding="utf-8") as f:
    f.write(json.dumps(line) + "\n")
