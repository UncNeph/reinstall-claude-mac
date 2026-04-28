# reinstall-claude-mac

All-in-one script to cleanly remove and reinstall Claude Desktop on macOS.

## What It Does

1. **Backs up** your `claude_desktop_config.json` and all config files
2. **Kills** all running Claude processes (graceful then force)
3. **Removes** the app, caches, preferences, WebKit data, logs
4. **Downloads** the latest universal DMG from Anthropic's verified URLs
5. **Installs** to `/Applications` and clears Gatekeeper quarantine
6. **Restores** your MCP config and launches Claude

## One-Liner (pipe to bash)

```bash
curl -fsSL https://raw.githubusercontent.com/UncNeph/reinstall-claude-mac/main/reinstall-claude-mac.sh | bash
```

## Or Download First, Then Run

```bash
curl -fsSL -o /tmp/reinstall-claude.sh https://raw.githubusercontent.com/UncNeph/reinstall-claude-mac/main/reinstall-claude-mac.sh
chmod +x /tmp/reinstall-claude.sh
/tmp/reinstall-claude.sh
```

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Download fails | Check internet/VPN. Manual: https://claude.com/download |
| "App is damaged" | `sudo xattr -cr /Applications/Claude.app` |
| MCP servers broken after reinstall | Verify absolute paths in `claude_desktop_config.json` |
| Permission denied | `sudo ./reinstall-claude-mac.sh` |

## License

MIT
