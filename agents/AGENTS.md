# Global agent instructions

Shared by Claude Code, Codex, and agy. Stow installs this file as
`~/.codex/AGENTS.md`, `~/.gemini/config/AGENTS.md`, and `~/.claude/AGENTS.md`
(imported by `~/.claude/CLAUDE.md`).

## "Send to the neo"

"The neo" is the user's MacBook. When the user says "send to the neo" or "put it
on the neo", send the file(s) to that MacBook over Tailscale with Taildrop:

```sh
tailscale file cp <file>... <neo-device>:
```

- Find `<neo-device>` with `tailscale status`: it is the macOS peer whose name
  contains `neo`. Do not hard-code its name or address.
- If the peer is offline, tell the user. Do not use a different transfer method
  without asking.
- Before you send an HTML mockup or preview that links to local CSS, JS, or
  images, put those assets inline in one standalone `.html` file in a temporary
  directory. Send that file, so it opens on the MacBook without broken links.
