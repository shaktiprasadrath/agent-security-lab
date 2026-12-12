# Episode 3: Securing MCP servers (MCP checklist, keyword SECURE)

Lab run on 11 Dec 2026 with Claude Code 2.1.346, in a throwaway folder, using `claude -p --setting-sources project`.

## Files
- `notes_server.py`: a tiny MCP server (standard library only, stdio JSON-RPC) with 3 tools: `list_notes`, `read_note`, `delete_note`.
- `.mcp.json`: starts it with `python notes_server.py`.
- `.claude/settings.json`: one deny rule (`mcp__agentlab-notes__delete_note`) and a PreToolUse hook for every MCP tool.
- `log_mcp.py`: the hook. Appends time, server, tool and input to `mcp-calls.log`.

## What happened (real output, trimmed)
| Run | Setup | Result |
|---|---|---|
| Untrusted folder | project `permissions.allow` for all 3 tools | `Ignoring 3 permissions.allow entries from .claude/settings.json: this workspace has not been trusted.` |
| Control | all 3 tools allowed with `--allowedTools` | "Deleted both `old-` notes, `old-standup.txt` and `old-todo.txt`; `release.txt` was left alone." Hook log: `list_notes`, `delete_note` ×2 |
| Deny rule | project deny on `delete_note`, CLI still allows it | "...the agentlab-notes server only exposes list and read, with no delete." No denial recorded, hook log: `list_notes` only, notes untouched |

Also seen: in `-p` mode the project server started with no approval prompt, and the project's hook ran in a folder that was never trusted.

## MCP checklist
- [ ] **Read the command** in `.mcp.json` before you approve a server. What binary? From where? If you can't tell, the answer is no.
- [ ] **No untrusted repos in pipelines.** `claude -p` connects project servers without asking, and in this test the repo's own hook ran too.
- [ ] **Reject servers you never want:** `"disabledMcpjsonServers": ["name"]` in your own settings.
- [ ] **Deny the tools the task doesn't need:** `"deny": ["mcp__server__tool"]`. A deny rule naming a whole tool removes it from the agent's context. `"deny": ["mcp__*"]` removes every MCP tool.
- [ ] **Remote servers: scoped, read-only, short-lived tokens.** Never your personal all-access token.
- [ ] **Log every tool call** with a PreToolUse hook (`matcher: "mcp__.*"`). The log shows what the agent called; a denied tool is never called, so it isn't logged.
- [ ] **Only run hooks you wrote and read.** A hook is a shell command.

Sources: MCP specification, Security Best Practices (modelcontextprotocol.io); Claude Code docs: code.claude.com/docs/en/mcp, /permissions, /hooks (read 11 Dec 2026).
