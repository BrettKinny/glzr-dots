# Keyboard cheat sheet — Omarchy + Windows

Use the same pattern on both systems: **`Mod` = `Super` on Omarchy and `Alt` on
Windows**.

| Layer | Modifier |
| --- | --- |
| OS / window manager | `Mod`, `Mod+Shift` |
| Herdr | `Ctrl+Shift` |
| Focused app (ttt, Zen, shells) | `Ctrl`, plus `Ctrl+Shift` where Herdr has no claim |

## Windows and workspaces

| Action | Shortcut |
| --- | --- |
| Close / fullscreen | `Mod+W` / `Mod+F` |
| Cycle width: 50% → default → full | Windows only: `Mod+Shift+W` |
| Toggle split direction / floating | `Mod+J` / Omarchy: `Mod+T` · Windows: `Mod+Shift+V` |
| Focus window | `Mod+Arrow` |
| Move window | `Mod+Shift+Arrow` |
| Workspace 1–10 | `Mod+1..0` |
| Move window to workspace and follow | `Mod+Shift+1..0` |
| Next / previous workspace | `Mod+Tab` / `Mod+Shift+Tab` |
| Previous workspace | `Mod+Ctrl+Tab` |
| Resize width | Omarchy: `Mod+-` grow, `Mod+=` shrink · Windows: `Mod+=` grow, `Mod+-` shrink |
| Resize height | `Mod+Shift+=` grow / `Mod+Shift+-` shrink |

## Launchers

| Job | Shortcut | Omarchy | Windows |
| --- | --- | --- | --- |
| Terminal | `Mod+Enter` | Default terminal | Windows Terminal |
| Browser | `Mod+Shift+B` | Default browser | Zen |
| Editor | `Mod+Shift+N` | ttt | ttt |
| Files | `Mod+Shift+F` | yazi | yazi |
| Notes | `Mod+Shift+O` | Obsidian | Obsidian |
| Email | `Mod+Shift+E` | Email web app | Outlook |
| Calendar | `Mod+Shift+C` | gcal-tui | Outlook Calendar |
| Messaging | `Mod+Shift+G` | Signal | Teams |
| AI | `Mod+Shift+A` | Gemini | Gemini |
| Daily brief | `Mod+Shift+D` | — | Start Menu `Daily Brief.lnk` hotkey |
| Jira issue (key, number → default project, or search) | `Mod+Shift+J` | — | Jira jump (CmdPal ext, ~/dev/JiraJump) |

## Clipboard

| Action | Shortcut |
| --- | --- |
| Copy / paste / cut | `Mod+C` / `Mod+V` / `Mod+X` |
| Clipboard history | `Mod+Ctrl+V` |

These send universal clipboard chords, so they work in terminals and GUI apps.

## Shell line editing (pwsh on Windows, bash + ble.sh on Omarchy)

| Action | Shortcut |
| --- | --- |
| Accept grey suggestion / one word of it | `→` / `Ctrl+→` |
| Completion menu, then move through it | `Tab`, then `Tab` / `Shift+Tab` / arrows |
| History matching what's typed | `↑` / `↓` |
| Fuzzy history / files | `Ctrl+R` / `Ctrl+T` |
| Run a pasted or multi-line command | `Ctrl+J` (`Enter` adds a line) |
| Toggle list view | `F2` |

A one-line command still runs on `Enter`. A multi-line paste waits for `Ctrl+J`
on both systems. On bash, `F2` turns on the auto-shown completion list (the closest
ble.sh has to PowerShell's prediction ListView).

## Herdr

ttt runs inside Herdr panes and there is no pass-through, so Herdr takes
only `Ctrl+Shift` chords ttt doesn't bind and leaves `Ctrl` to ttt. `Ctrl+Alt` is out: Omarchy's physical Alt is
`Super`, so the chord never reaches Herdr there. The rest is on the `F9` prefix.

| Action | Shortcut |
| --- | --- |
| New tab / close tab / close pane | `Ctrl+Shift+T` / `Ctrl+Shift+W` / `F9 X` |
| Next / previous workspace (same chord as Zen's tabs) | `Ctrl+Tab` / `Ctrl+Shift+Tab` |
| Next / previous tab | `Ctrl+Shift+.` / `Ctrl+Shift+,` · `F9 N` / `F9 P` |
| Select tab / focus agent | `Ctrl+Shift+1..9` / `F9 Shift+1..9` |
| Help / detach | `Ctrl+?` / `Ctrl+Shift+Q` |
| Focus pane | `Ctrl+Alt+←/→` · `F9 H/J/K/L` |
| Move pane | `F9 Shift+H/J/K/L` |
| Side ttt (explorer + git): open / toggle focus | `F9 E` |
| Sidebar / go to | `Ctrl+Shift+B` / `F9 G` |
| Split vertical / horizontal | `Ctrl+Shift+\` / `Ctrl+Shift+-` |
| Zoom pane / new workspace | `F9 Z` / `Ctrl+Shift+N` |
| New worktree workspace / open on-disk worktree | `Ctrl+Shift+Y` / `F9 Shift+O` |
| Close workspace / remove worktree | `Ctrl+Shift+D` / `Ctrl+Shift+Backspace` |
| Pick URL / file path (Windows): files open in side ttt, else the ttt window | `Ctrl+Shift+U` |

`F9` remains the Herdr recovery prefix, and every command still answers to its
`F9` form. System-only extras: Omarchy uses `Alt+Space` for hold-to-dictate;
Windows uses `Mod+R` for resize mode, `Mod+Shift+R` to reload GlazeWM,
`Mod+Shift+X` to redraw and `Mod+Shift+Q` to exit it.

## ttt

VS Code-style `Ctrl+Shift` views; otherwise defaults, except where GlazeWM (`Alt`) takes the key.
Inside a Herdr pane, `Ctrl+Tab` / `Ctrl+Shift+Tab` go to Herdr; cycle ttt tabs with `Ctrl+PgDn` / `Ctrl+PgUp`.

| Action | Shortcut |
| --- | --- |
| Command palette / quick open | `Ctrl+P` / `Ctrl+T` |
| Explorer / search / changes / outline / PRs | `Ctrl+Shift+E` / `F` / `G` / `O` / `P` |
| Focus sidebar | `Ctrl+E` |
| Sidebar / replace | `Ctrl+B` / `Ctrl+H` |
| Next / previous tab | `Ctrl+Tab` / `Ctrl+Shift+Tab` · `Ctrl+PgDn` / `Ctrl+PgUp` |
| Move line / add cursor | `Ctrl+Shift+PgUp/PgDn` / `Ctrl+Shift+↑/↓` |
| Go to definition / references / implementation | `F12` / `Shift+F12` / `Ctrl+F12` |
| Hover / autocomplete / LSP chords | `Ctrl+I` / `Ctrl+U` / `Ctrl+L …` |
| Terminal / bottom panel / menu bar / File menu | `` Ctrl+` `` / `Ctrl+J` / `F10` / `Ctrl+F10` |
| Delete line | `Ctrl+Shift+K` |

## Claude Code

| Action | Shortcut |
| --- | --- |
| Copy last reply (`/copy`; picker if it has boxes or code) | `Ctrl+Shift+C` |

## yazi

Defaults, plus:

| Action | Shortcut |
| --- | --- |
| New tab / close tab (quits on the last) | `Ctrl+T` / `Ctrl+W` |
| lazygit / shell in this folder (pwsh on Windows, bash on Omarchy) | `Ctrl+G` / `!` |
| Maximise / restore the preview | `T` |
| Hide / show the parent pane (remembered across restarts) | `Ctrl+B` |
| Scroll the preview | `Shift+↑/↓` (or `K`/`J`) |
| Go to Work Notes / dev / OneDrive (Windows) | `g w` / `g v` / `g o` |
| Copy selection as files (paste into Outlook, Teams, Explorer) — Windows | `Mod+C` (`Ctrl+Insert`) |

## Zen (Windows)

Splits and sidebar follow Herdr; `Ctrl+T/W/N/Tab` stay browser-standard. GlazeWM
owns `Mod+Arrow`, so `Alt+←` never reaches Zen. Vimium handles in-page keys.

| Action | Shortcut |
| --- | --- |
| Back / forward | `Backspace` · `Ctrl+,` / `Ctrl+.` · Vimium `H` / `L` |
| Split vertical / horizontal | `Ctrl+\` / `Ctrl+Shift+\` |
| Unsplit | `Ctrl+Shift+W` |
| Sidebar (compact mode) | `Ctrl+Shift+B` |
| Go to open tab | `Ctrl+G` or Vimium `T` |
| Next / previous tab | Vimium `J` / `K` |
| Next / previous Zen workspace | `Ctrl+Alt+→` / `Ctrl+Alt+←` |
| Link hints / copy URL | Vimium `f` / `yy` |
