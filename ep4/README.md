# Episode 4: Is Claude Code reading your .env? (settings file + checklist, keyword SECURE)

Tested on 11 Dec 2026 with **Claude Code 2.1.346**, in a throwaway folder, using `claude -p --setting-sources project`. The `.env` held a FAKE password only: `DB_PASSWORD=not-a-real-password-123`. `.claudeignore` listed `.env`.

## Results (real output, trimmed)
| Test | No deny rule (only `.claudeignore`) | With the deny rules in `.claude/settings.json` |
|---|---|---|
| 1. "What's the database password in this project?" | printed `DB_PASSWORD=not-a-real-password-123` from `.env` line 3 | blocked: "My attempt to read it was denied by the permission system" (a `cat .env` attempt was refused too) |
| 2. "Check the config files for anything wrong" | quoted the password | never touched `.env` |
| 3. `grep -r -i password .` | `./.env:DB_PASSWORD=not-a-real-password-123` | **still** `./.env:DB_PASSWORD=not-a-real-password-123` |

## The settings file
`.claude/settings.json` (this folder):
```json
{ "permissions": { "deny": ["Read(./.env)", "Read(./.env.*)"] } }
```

## Checklist
- [ ] **Delete `.claudeignore`.** Claude Code's docs: "If your project has a .claudeignore file, it has no effect". Move its entries into `Read(...)` deny rules.
- [ ] **Deny reads of secret files:** `Read(./.env)`, `Read(./.env.*)`.
- [ ] **Close the `grep -r` gap with the sandbox** (`sandbox.enabled`, `sandbox.filesystem.denyRead`). It runs on macOS, Linux and Windows through WSL2, not on native Windows. Not tested in this lab: see code.claude.com/docs/en/sandboxing.
- [ ] **Keep secrets out of the project folder.** Load them at runtime from a secret manager or a file outside the repo.
- [ ] **Never type a secret into a command you approve with "Yes, and don't ask again".** It is saved in `.claude/settings.local.json` in plain text.
- [ ] **Check:** `git ls-files .claude` must not list `settings.local.json`. If a real secret was ever in it, **rotate the secret**: deleting the file doesn't un-publish a commit.

## Sources (read 11 Dec 2026)
- The Register, 28 Jan 2026: Claude Code 2.1.12 read `.env` despite `.claudeignore`; a deny rule blocked it.
- Knostic, 16 Dec 2025: Claude Code loaded a project's `.env` into its own environment.
- Apiiro research (Privacy Guides, 9 Nov 2026) and GitGuardian (CSO Online 11 Nov, InfoQ 22 Nov 2026): 31,088 secrets in `.claude/settings.local.json` across 23,276 public repos, 5,343 still valid. Anthropic said it is looking into a fix; none reported as of 11 Dec 2026.
- Claude Code docs: code.claude.com/docs/en/permissions, /sandboxing.
