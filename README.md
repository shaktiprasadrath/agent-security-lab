# agent-security-lab

Free files from **The Deploy Lab** YouTube series *AI Agent Security*: every demo is run for real in a local Kubernetes lab, then explained.

Everything here is a lab. The "prod" namespace is pretend (`agentlab-prod`), and nothing real lives in it.

| Episode | Folder | What's inside |
|---|---|---|
| 1. An AI agent deleted prod. One Kyverno policy said no | [`ep1/`](ep1/) | the policy, the demo namespace, the real terminal output, the install checklist, the cleanup checklist |
| 2. Is your AI agent really sandboxed? Docker vs gVisor | [`ep2/`](ep2/) | the RuntimeClass, the kind config, the agent pods, the gVisor checks, the real demo output, the checklist |
| 3. Securing MCP servers | [`ep3/`](ep3/) | a tiny MCP server, the .mcp.json, the deny rule and logging hook settings, the checklist |
| 4. Claude Code still reads your .env | [`ep4/`](ep4/) | the Read deny rules settings file, the test results (fake password only), the checklist |
| 5. Your AI agent doesn't need admin: read-only Kubernetes access | [`ep5/`](ep5/) | the ServiceAccount + Role + RoleBinding YAML, the can-i checks, the Claude Code test, the checklist |
| 6. A cloned repo can run code through your AI agent | [`ep6/`](ep6/) | the before-you-trust checklist, the hidden character check, the full test results |
| 7. External Secrets Operator with HashiCorp Vault | [`ep7/`](ep7/) | the YAML, the secrets checklist, the six tests and their results |

More episodes are added as they go live.

## Use at your own risk

These are teaching examples. Read every file before you apply it, try it on a throwaway cluster first, and scope any policy as tightly as you can.
