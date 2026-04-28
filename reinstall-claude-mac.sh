#!/bin/bash
# ============================================================================
# reinstall-claude-mac.sh
# All-in-one: Kill → Uninstall → Clean → Download → Install Claude Desktop
# Usage: chmod +x reinstall-claude-mac.sh && ./reinstall-claude-mac.sh
# ============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
info() { echo -e "${CYAN}[→]${NC} $1"; }
err()  { echo -e "${RED}[✗]${NC} $1"; }

BACKUP_DIR="$HOME/.claude-backup-$(date +%Y%m%d%H%M%S)"

echo ""
echo -e "${CYAN}══════════════════════════════════════════════════${NC}"
echo -e "${CYAN}   Claude Desktop — Clean Reinstall Script${NC}"
echo -e "${CYAN}══════════════════════════════════════════════════${NC}"
echo ""

# ── Step 1: Backup MCP config ──────────────────────────────────────────────
info "Step 1/6: Backing up configuration..."

MCP_CONFIG="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
CLAUDE_SUPPORT="$HOME/Library/Application Support/Claude"

if [[ -d "$CLAUDE_SUPPORT" ]]; then
    mkdir -p "$BACKUP_DIR"
    for f in "$CLAUDE_SUPPORT"/*.json "$CLAUDE_SUPPORT"/*.yaml "$CLAUDE_SUPPORT"/*.yml; do
        [[ -f "$f" ]] && cp "$f" "$BACKUP_DIR/" 2>/dev/null && log "Backed up: $(basename "$f")"
    done
else
    warn "No existing Claude config directory found — skipping backup."
fi

# ── Step 2: Kill running processes ─────────────────────────────────────────
info "Step 2/6: Killing Claude processes..."

pkill -f "Claude" 2>/dev/null && log "Claude processes terminated." || warn "No Claude processes running."
sleep 2

if pgrep -f "Claude" >/dev/null 2>&1; then
    pkill -9 -f "Claude" 2>/dev/null
    warn "Force-killed stubborn processes."
    sleep 1
fi

# ── Step 3: Remove old installation ───────────────────────────────────────
info "Step 3/6: Removing old Claude Desktop..."

if [[ -d "/Applications/Claude.app" ]]; then
    rm -rf "/Applications/Claude.app"
    log "Removed /Applications/Claude.app"
else
    warn "No Claude.app found in /Applications."
fi

DIRS_TO_CLEAN=(
    "$HOME/Library/Caches/com.anthropic.claudefordesktop"
    "$HOME/Library/HTTPStorages/com.anthropic.claudefordesktop"
    "$HOME/Library/WebKit/com.anthropic.claudefordesktop"
    "$HOME/Library/Saved Application State/com.anthropic.claudefordesktop.savedState"
    "$HOME/Library/Logs/Claude"
)

for dir in "${DIRS_TO_CLEAN[@]}"; do
    [[ -d "$dir" ]] && rm -rf "$dir" && log "Cleaned: $dir"
done

PLIST="$HOME/Library/Preferences/com.anthropic.claudefordesktop.plist"
[[ -f "$PLIST" ]] && rm -f "$PLIST" && log "Removed preferences plist."

[[ -d "$CLAUDE_SUPPORT" ]] && rm -rf "$CLAUDE_SUPPORT" && log "Removed Application Support/Claude directory."

log "Old installation fully removed."

# ── Step 4: Download latest Claude Desktop ─────────────────────────────────
info "Step 4/6: Downloading latest Claude Desktop..."

# Verified from https://claude.com/download (Feb 2026)
DMG_PRIMARY="https://claude.ai/api/desktop/darwin/universal/dmg/latest/redirect"
DMG_FALLBACK="https://storage.googleapis.com/osprey-downloads-c02f6a0d-347c-492b-a752-3e0651722e97/nest/Claude.dmg"

TMPDIR_DL=$(mktemp -d)
DMG_PATH="$TMPDIR_DL/Claude.dmg"

ARCH=$(uname -m)
log "Detected architecture: $ARCH (universal binary covers both Intel and Apple Silicon)"

if curl -fSL --progress-bar -o "$DMG_PATH" "$DMG_PRIMARY"; then
    log "Downloaded from primary URL."
elif curl -fSL --progress-bar -o "$DMG_PATH" "$DMG_FALLBACK"; then
    warn "Primary URL failed — downloaded from fallback."
else
    err "All download URLs failed."
    err "Manual download: https://claude.com/download"
    rm -rf "$TMPDIR_DL"
    exit 1
fi

log "Download complete: $(du -h "$DMG_PATH" | cut -f1)"

# ── Step 5: Mount and Install ──────────────────────────────────────────────
info "Step 5/6: Installing Claude Desktop..."

MOUNT_POINT=$(hdiutil attach "$DMG_PATH" -nobrowse -quiet 2>/dev/null | grep "/Volumes" | awk -F'\t' '{print $NF}')

if [[ -z "$MOUNT_POINT" ]]; then
    err "Failed to mount DMG."
    rm -rf "$TMPDIR_DL"
    exit 1
fi

log "DMG mounted at: $MOUNT_POINT"

if [[ -d "$MOUNT_POINT/Claude.app" ]]; then
    cp -R "$MOUNT_POINT/Claude.app" /Applications/
    log "Claude.app installed to /Applications."
else
    err "Claude.app not found in DMG. Contents:"
    ls -la "$MOUNT_POINT/"
    hdiutil detach "$MOUNT_POINT" -quiet 2>/dev/null
    rm -rf "$TMPDIR_DL"
    exit 1
fi

hdiutil detach "$MOUNT_POINT" -quiet 2>/dev/null
rm -rf "$TMPDIR_DL"
log "DMG unmounted and temp files cleaned."

xattr -cr /Applications/Claude.app 2>/dev/null && log "Cleared quarantine attributes."

# ── Step 6: Restore config and launch ─────────────────────────────────────
info "Step 6/6: Restoring configuration and launching..."

if [[ -f "$BACKUP_DIR/claude_desktop_config.json" ]]; then
    mkdir -p "$HOME/Library/Application Support/Claude"
    cp "$BACKUP_DIR/claude_desktop_config.json" "$MCP_CONFIG"
    log "MCP config restored from backup."
fi

open -a "Claude"
log "Claude Desktop launched."

echo ""
echo -e "${GREEN}══════════════════════════════════════════════════${NC}"
echo -e "${GREEN}   Claude Desktop reinstalled successfully!${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════${NC}"
echo ""
echo -e "  Config backup:  ${CYAN}$BACKUP_DIR/${NC}"
echo -e "  MCP config:     ${CYAN}$MCP_CONFIG${NC}"
echo -e "  Architecture:   ${CYAN}$ARCH${NC}"
echo ""
