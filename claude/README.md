# Claude Code

Only the portable parts of `~/.claude`.

## md-polish

Mod: restyles replies in the terminal (headings, callouts, framed code, `copy` button
on quote boxes).

```powershell
claude plugin marketplace add "$env:USERPROFILE\.glzr\claude"
claude plugin install md-polish@glzr
```

Read in place: edit → `/reload-plugins`, no reinstall. After edits:

```powershell
claude plugin validate "$env:USERPROFILE\.glzr\claude\md-polish"
claude plugin test "$env:USERPROFILE\.glzr\claude\md-polish"
```

Mod API is build-specific (written against 2.1.351). Recheck after Claude updates.

## Settings

Merge into `~/.claude/settings.json`:

```json
{
  "maxProseWidth": 100,
  "tui": "fullscreen"
}
```

`maxProseWidth` must match `PROSE_WIDTH` in `md-polish/hooks/register.tsx`.

**Never track `settings.json` itself**: its `env` block holds API tokens.

## Keybindings

`keybindings.json` is a tracked copy, not a link:

```powershell
# Deploy repo -> live (after cloning):
Copy-Item "$env:USERPROFILE\.glzr\claude\keybindings.json" "$env:USERPROFILE\.claude\keybindings.json"

# Capture live -> repo (after changing a binding):
Copy-Item "$env:USERPROFILE\.claude\keybindings.json" "$env:USERPROFILE\.glzr\claude\keybindings.json"
```
