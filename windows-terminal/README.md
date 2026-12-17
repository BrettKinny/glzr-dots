# Windows Terminal

`settings.json` for Windows Terminal, tracked because it is the **middle layer** of
the keyboard stack and is easy to forget when rebuilding a machine.

Herdr and ttt run inside WT, so WT gets first refusal on every keystroke that
GlazeWM hasn't already claimed. Left stock, it silently eats editor keys.

## What's changed from stock

The bindings below are disabled with `{ "id": "unbound", "keys": "..." }` — the mechanism
Microsoft documents for exactly this case, "when using underlying terminal
applications (such as VIM)". The unbound key falls through to the app.

| Unbound | Why |
|---|---|
| `Ctrl+C` / `Ctrl+V` | were custom-bound to WT's own clipboard, so **the editor never received them at all** |
| `Ctrl+Shift+↑`/`↓` | WT scroll — needed for ttt's add-cursor-above/below |
| `Ctrl+Shift+F` | WT find — needed for ttt's search view |
| `Ctrl+Shift+Home`/`End`, `Ctrl+Shift+PgUp`/`PgDn` | WT scroll — needed for ttt's document selection and move-line |
| `Alt+arrows`, `Alt+Shift+arrows`, `Alt+Shift+-`/`=`, `Alt+Shift+D`, `Alt+Enter` | WT panes/focus/fullscreen — GlazeWM owns the whole `Alt` namespace |
| `Ctrl+Shift+T`/`W`/`P`/`Space`, `Ctrl+Tab`, `Ctrl+Shift+Tab`, `Ctrl+,`, `Ctrl+Shift+,` | WT tabs, palette, settings — ttt has its own |
| `Ctrl+Shift+.` | WT suggestions menu — Herdr's next tab (`Ctrl+Shift+,` is previous) |
| `Ctrl+T`/`W`/`B`/`G`, `Ctrl+arrows`, `Ctrl+Shift+Z`, `Ctrl+\`, `Ctrl+Shift+\`, `Ctrl+Shift+B`/`N`/`G` | app layer: must reach ttt or the shell directly |

Terminal clipboard stays on `Ctrl+Shift+C` / `Ctrl+Shift+V`.

`copyOnSelect` is on: a mouse selection lands on the clipboard, matching foot's
`selection-target=both` on Omarchy.

WT drops `Ctrl+digit` and `Ctrl+Shift+digit` chords before the app sees them: the VT input encoding has
no representation for them (microsoft/terminal#7746). A `sendInput` action translates:

- `Ctrl+Shift+1`–`9` → `ESC [20~` (F9) + digit (`User.herdrTab1`–`9`) → Herdr `prefix+1..9` (select tab)

Cost: in a plain shell tab the chord types that sequence.

### Layers

`Alt` = GlazeWM, `Ctrl+Shift` = Herdr, `Ctrl` = the focused app. WT's
own shortcuts aren't used, so anything it would eat on those layers is unbound.
See [`../KEYBOARD.md`](../KEYBOARD.md).

**Rationale:** GlazeWM already manages windows and Herdr/ttt manage splits and
tabs, so WT's equivalents were redundant middlemen competing for keys. The tradeoff
is that WT panes are no longer available in plain shell tabs — use GlazeWM's tiling
instead.

## Wiring

Unlike GlazeWM and Zebar, WT's config path isn't `~/.glzr`, and unlike the
PowerShell profile it has no include/shim mechanism and no `--config` flag. So this
is a **tracked copy**, not a link:

```powershell
$live = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"

# Deploy repo -> live (after cloning):
Copy-Item "$env:USERPROFILE\.glzr\windows-terminal\settings.json" $live

# Capture live -> repo (after changing something in WT's settings UI):
Copy-Item $live "$env:USERPROFILE\.glzr\windows-terminal\settings.json"
```

A junction is wrong here because `LocalState\` also holds runtime state, and a
symlink or hardlink on the single file is unreliable: WT rewrites `settings.json`
wholesale when you change anything in its settings UI, and a write-temp-then-rename
replaces the link with a regular file.

**The cost of a copy is silent drift.** Check before assuming they match:

```powershell
$live = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
(Get-FileHash $live).Hash -eq (Get-FileHash "$env:USERPROFILE\.glzr\windows-terminal\settings.json").Hash
```

WT also **reformats and re-orders** the file when its UI saves, so expect noisy
diffs after touching settings through the UI rather than by hand.

## Fonts

Text settings depend on a font that isn't tracked here. Install per-user from the
Nerd Fonts `Lilex.zip` release (v3.4.0 used):

- Faces: `LilexNerdFont-{Regular,Italic,Medium,MediumItalic,Bold,BoldItalic}.ttf`
- Bold = real Bold (700): WT hard-codes bold to 700 (`AtlasEngine.cpp`) and this build
  has no SemiBold
- Font installed while WT runs may not be found → silent Consolas fallback, warning only
  on font resize. Close every WT window, reopen
- Trialled 2026-12: FiraCode Nerd Font (previous), Monaspace Argon, Consolas
- `"intenseTextStyle": "all"` → bold drawn in a heavier font (default `bright` changes
  no weight)
- `"antialiasingMode": "cleartype"` only renders at opacity 100. Any translucency →
  WT falls back to grayscale (`AtlasEngine.api.cpp`), hence no `opacity` key
- `unfocusedAppearance` → 80% acrylic on unfocused windows only (grayscale there)
- Font changes need every WT window closed: one process serves all windows

## Note on `$schema`

The tracked file keeps WT's `"$schema": "https://aka.ms/terminal-profiles-schema"`,
so editors that understand it will validate and autocomplete. Profile GUIDs are
machine-independent for the built-in profiles (PowerShell, cmd, Azure Cloud Shell),
but any GUID for a profile WT generated by discovering an installed distro or app
may not resolve on another machine — check `defaultProfile` after deploying to a
new box.
