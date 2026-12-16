# glzr-dots PowerShell profile
# Sourced by the real $PROFILE (a one-line shim in OneDrive's Documents\PowerShell).
# Everything tool-dependent is guarded so this loads cleanly on a fresh machine
# before the optional tools are installed.

#region Console encoding  ->  UTF-8 in, UTF-8 out
# MUST come before the starship region. `starship init powershell` emits a stub
# that runs `starship init powershell --print-full-init | Out-String`, and that
# inner capture is decoded with [Console]::OutputEncoding — which an interactive
# console leaves on the OEM codepage (437/850). The full init text contains a
# literal ❯ for the transient prompt, so on an OEM codepage it gets baked into
# the session as "Γ¥»" (U+276F's UTF-8 bytes E2 9D AF read as CP437) and stays
# broken for the life of the shell. The main prompt escapes this because
# starship's per-prompt calls pin StandardOutputEncoding to UTF8 themselves.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
#endregion

#region Init-script cache  ->  skip the per-shell `<tool> init` spawns
# starship init = two process spawns (~300ms), zoxide ~50ms, every shell. Output
# only changes with the exe, so cache it keyed on exe size+mtime: an upgrade
# misses and regenerates. Must sit below the encoding region (same ❯ trap).
function Get-CachedInit([string]$Name, [string]$Exe, [scriptblock]$Generate) {
    $i = Get-Item -LiteralPath $Exe
    $dir = Join-Path $env:LOCALAPPDATA 'glazewm\init-cache'
    $file = Join-Path $dir "$Name-$($i.Length)-$($i.LastWriteTimeUtc.Ticks).ps1"
    if (Test-Path $file) { return [IO.File]::ReadAllText($file) }
    $text = & $Generate | Out-String
    if (-not $text.Trim()) { return $text }  # don't cache a failed init
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Remove-Item (Join-Path $dir "$Name-*.ps1") -ErrorAction SilentlyContinue
    # temp+rename so a shell starting concurrently never reads a half-written file
    $tmp = "$file.$PID.tmp"
    [IO.File]::WriteAllText($tmp, $text)
    Move-Item -Force $tmp $file
    $text
}
#endregion

#region $EDITOR  ->  Microsoft Edit (the `edit` TUI)
# Covers anything that shells out to an editor: git, lazygit, and elio's fallback
# when no [[open.rules]] entry matches. A persistent User-scope env var is set too
# (so GUI-launched apps see it); this region is what makes a fresh clone work
# before that's been done.
#
# The value must be the FULL winget path, never the bare name `edit`: Windows 11
# ships its own edit.exe in System32, so anything resolving `edit` on PATH gets
# v1.2.1 instead of the v2.0.0 we installed. Aliases don't help — lazygit and git
# spawn the editor themselves and never see PowerShell's alias table.
#
# Resolved at load time (the winget package dir is version-stamped) so this
# survives upgrades; $editExe is reused by the `edit` alias further down.
#
# ~/.local/bin wins when present: that's the ~/dev/edit build whose DEFAULT_THEME is
# One Half Dark. Herdr answers the OSC 4 palette query but not OSC 10/11, and Edit
# needs all 18 replies before it adopts a terminal palette -- so panes inside Herdr
# fall back to the built-in theme. Delete the file to revert to stock winget Edit.
$editLocal = Join-Path $HOME '.local\bin\edit.exe'
$editExe = if (Test-Path $editLocal) { $editLocal } else {
    Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Microsoft.Edit_*" -Recurse -Filter edit.exe -ErrorAction SilentlyContinue |
        Sort-Object { [version]$_.VersionInfo.FileVersion } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}

# Don't clobber an explicit override from the parent process — but do correct a
# stale value we set ourselves on an earlier upgrade.
$editorTarget = if ($editExe) { $editExe } elseif (Get-Command edit.exe -ErrorAction SilentlyContinue) { 'edit' }
if ($editorTarget -and (-not $env:EDITOR -or $env:EDITOR -eq 'edit' -or $env:EDITOR -like '*\Microsoft.Edit_*' -or $env:EDITOR -like '*\.local\bin\edit.exe')) {
    $env:EDITOR = $editorTarget
    # Keep the User-scope copy in step for GUI-launched apps (writes only on drift).
    if ([Environment]::GetEnvironmentVariable('EDITOR', 'User') -ne $editorTarget) {
        [Environment]::SetEnvironmentVariable('EDITOR', $editorTarget, 'User')
    }
}
#endregion

#region PSReadLine  ->  inline predictions from history, menu-style tab
# InlineView default (F2 toggles to ListView). ListView rows are drawn below the
# input line, so anything that moves the cursor out from under PSReadLine orphans
# them on screen:
#   - Microsoft Edit (now $EDITOR, see the region above) runs in the alternate
#     screen buffer and doesn't restore the cursor row on exit, so the next
#     prompt is drawn near the top of the buffer while the list rows are still
#     keyed to the old, lower row. Dead "[History]" lines, one per `edit`.
#     Ctrl+L clears them. InlineView avoids this entirely.
#   - starship's transient prompt only pads the rows away if it saw ListView at
#     init time (it captures `$script:DoesUseLists` once), so this region MUST
#     stay above the starship region.
if (Get-Module PSReadLine) {
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    # Enter works like ble.sh on Omarchy: a pasted block never runs on its own.
    # Windows Terminal pastes as keystrokes (PSReadLine has no bracketed paste), so
    # an Enter with more keys already queued is part of a paste -> new line. Once
    # the buffer is multi-line, Enter keeps adding lines and Ctrl+J runs it all.
    # A typed single-line command still runs on Enter.
    # PSReadLine drains the console into its private _queuedKeys before handlers
    # run, so [Console]::KeyAvailable is false mid-paste (tested PSReadLine 2.4.5);
    # peek at the queue, and fall back to KeyAvailable if a release renames it.
    # Side effect: type-ahead (Enter then more keys while a command is still
    # running) also lands as one multi-line buffer -> Ctrl+J.
    $script:__psrlFlags  = [Reflection.BindingFlags]'NonPublic,Static,Instance'
    $script:__psrlSelf   = [Microsoft.PowerShell.PSConsoleReadLine].GetField('_singleton', $script:__psrlFlags)
    $script:__psrlQueued = [Microsoft.PowerShell.PSConsoleReadLine].GetField('_queuedKeys', $script:__psrlFlags)
    Set-PSReadLineKeyHandler -Key Enter -BriefDescription AcceptOrNewline -Description 'Run a one-line command; add a line in a paste or multi-line buffer (Ctrl+J runs)' -ScriptBlock {
        $line = $null; $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
        $pasting = $false
        try { $pasting = $script:__psrlQueued.GetValue($script:__psrlSelf.GetValue($null)).Count -gt 0 } catch { }
        if (-not $pasting) { try { $pasting = [Console]::KeyAvailable } catch { } }
        if ($pasting -or $line.Contains("`n")) {
            [Microsoft.PowerShell.PSConsoleReadLine]::AddLine()
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
        }
    }
    Set-PSReadLineKeyHandler -Chord Ctrl+j -Function AcceptLine
    # CompletionPredictor supplies the "Plugin" half of HistoryAndPlugin
    # (tab-completion-based suggestions, not just history). Same no-ListAvailable
    # reasoning as PSFzf below: just try the import.
    Import-Module CompletionPredictor -ErrorAction SilentlyContinue
    # Prediction needs a VT-capable, non-redirected console; swallow the error
    # when the profile is sourced in a plain/redirected host (e.g. from a script).
    try {
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin -PredictionViewStyle InlineView -ErrorAction Stop
    } catch { }
}
#endregion

#region Prompt  ->  starship (config in ./starship.toml, ANSI-themed)
# Must stay above the "Terminal cwd tracking" region, which wraps whatever
# prompt function this installs, and below the two regions above — see their
# notes for why the order is load-bearing.
$starshipExe = (Get-Command starship -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if ($starshipExe) {
    $env:STARSHIP_CONFIG = Join-Path $PSScriptRoot 'starship.toml'
    # --print-full-init is what the `starship init powershell` stub spawns anyway
    Invoke-Expression (Get-CachedInit starship $starshipExe { & $starshipExe init powershell --print-full-init })
    # Transient prompt: once a command is submitted, redraw the prompt that ran
    # it as a bare glyph. Scrollback becomes a clean column of commands instead
    # of a repeated path/git wall. Needs a VT-capable host, so don't let a
    # redirected/plain host (e.g. sourcing this from a script) take the profile
    # down with it.
    try { Enable-TransientPrompt } catch { }
}
# Previous prompt, kept for a one-line revert (winget: JanDeDobbeleer.OhMyPosh):
# if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
#     oh-my-posh init pwsh | Invoke-Expression
# }
#endregion

#region zoxide  ->  `z <dir>` to jump, `zi` for interactive picker
# (Replaces the `cd` muscle memory with frecency-based jumping.)
$zoxideExe = (Get-Command zoxide -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if ($zoxideExe) {
    Invoke-Expression (Get-CachedInit zoxide $zoxideExe { & $zoxideExe init powershell })
}
#endregion

#region fzf + PSFzf  ->  Ctrl+T fuzzy file finder, Ctrl+R history
# Use fd for the file walk (fast, respects .gitignore, skips .git) and bat for previews.
if (Get-Command fzf -ErrorAction SilentlyContinue) {
    $env:FZF_DEFAULT_OPTS = '--height 60% --layout=reverse --border --info=inline --cycle'

    if (Get-Command fd -ErrorAction SilentlyContinue) {
        $env:FZF_DEFAULT_COMMAND = 'fd --type f --hidden --follow --exclude .git'
        $env:FZF_CTRL_T_COMMAND  = $env:FZF_DEFAULT_COMMAND
        $env:FZF_ALT_C_COMMAND   = 'fd --type d --hidden --follow --exclude .git'
    }
    if (Get-Command bat -ErrorAction SilentlyContinue) {
        $env:FZF_CTRL_T_OPTS = '--preview "bat --color=always --style=numbers --line-range :300 {}"'
    }

    # PSFzf's import costs ~300ms (compiles C#, spawns fzf, probes for scoop), so
    # bind stub chords that import it on first press; Set-PsFzfOption then swaps
    # in the real handlers. A failed import is the not-installed guard: no
    # `Get-Module -ListAvailable` walk (~90ms, one PSModulePath entry is OneDrive).
    function Initialize-PsFzf {
        if (-not (Get-Module PSFzf)) {
            Import-Module PSFzf -Global -ErrorAction SilentlyContinue
            if (-not (Get-Module PSFzf)) { return $false }
            Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
        }
        $true
    }
    if (Get-Module PSReadLine) {
        Set-PSReadLineKeyHandler -Chord Ctrl+t -ScriptBlock { if (Initialize-PsFzf) { Invoke-FzfPsReadlineHandlerProvider } }
        Set-PSReadLineKeyHandler -Chord Ctrl+r -ScriptBlock {
            if (Initialize-PsFzf) { Invoke-FzfPsReadlineHandlerHistory }
            else { [Microsoft.PowerShell.PSConsoleReadLine]::ReverseSearchHistory() }
        }
    }
}
#endregion

#region eza  ->  modern `ls` (git status, icons, tree)
if (Get-Command eza -ErrorAction SilentlyContinue) {
    Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
    function ls { eza --icons --group-directories-first @args }
    function ll { eza -l --icons --git --group-directories-first @args }
    function la { eza -la --icons --git --group-directories-first @args }
    function lt { eza --tree --level=2 --icons @args }
}
#endregion

#region bat  ->  `cat` with syntax highlighting
if (Get-Command bat -ErrorAction SilentlyContinue) {
    Remove-Item Alias:cat -Force -ErrorAction SilentlyContinue
    function cat { bat --style=plain --paging=never @args }
}
#endregion

#region gsudo  ->  `sudo` (only if Windows has no native sudo)
# Native sudo checked first: a missed Get-Command scans every module for an
# autoload match (~90ms), and gsudo is the one that's usually absent.
if (-not (Get-Command sudo -ErrorAction SilentlyContinue) -and (Get-Command gsudo -ErrorAction SilentlyContinue)) {
    Set-Alias sudo gsudo
}
#endregion

#region glow  ->  wrap to window width
# glow can't read the console width on Windows and falls back to 80 cols (capped
# at 120 when it can). Pass -w ourselves unless the caller already did.
$glowExe = (Get-Command glow -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if ($glowExe) {
    function glow {
        $a = if ($args -match '^(-w|--width)') { $args } else { @('-w', [Math]::Max(40, $Host.UI.RawUI.WindowSize.Width - 4)) + $args }
        # Functions don't forward pipeline input to native exes; only pipe when there is
        # some, else glow sees a redirected stdin and skips its TUI.
        if ($MyInvocation.ExpectingInput) { $input | & $script:glowExe @a } else { & $script:glowExe @a }
    }
}
#endregion

#region Small Linux-reflex helpers
# `which <cmd>` -> resolved path, like the Unix builtin
function which { (Get-Command @args -ErrorAction SilentlyContinue).Source }
# `touch <file>` -> create if missing, bump timestamp if it exists (no truncate)
function touch {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path $Path) { (Get-Item $Path).LastWriteTime = Get-Date }
    else { New-Item -ItemType File -Path $Path | Out-Null }
}
#endregion

#region yazi  ->  `y` = yazi + cd to its last dir on quit (config: ~/.glzr/yazi, junctioned)
if (Get-Command yazi -CommandType Application -ErrorAction SilentlyContinue) {
    # Mime detection needs file(1); Git's build is the one that handles Unicode names.
    # User-scope var is the real setting; this covers a fresh clone.
    $gitFile = 'C:\Program Files\Git\usr\bin\file.exe'
    if (-not $env:YAZI_FILE_ONE -and (Test-Path $gitFile)) { $env:YAZI_FILE_ONE = $gitFile }

    function y {
        $tmp = (New-TemporaryFile).FullName
        try {
            yazi.exe @args --cwd-file="$tmp"
            $cwd = Get-Content -LiteralPath $tmp -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($cwd -and $cwd -ne $PWD.Path -and (Test-Path -LiteralPath $cwd -PathType Container)) {
                Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
            }
        } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}
#endregion

#region fresh  ->  keymap lives in this repo, not %APPDATA%
# The keymap is versioned at ~/.glzr/fresh/config.json and paired with the GlazeWM
# bindings — see that dir's README for the Alt / Ctrl+Alt layering.
#
# Fresh defaults to %APPDATA%\fresh\config.json. We deliberately do NOT keep a copy
# there: a second config file drifts silently, and the hardlink we tried first was
# broken by any write-temp-then-rename save (Fresh's own Settings UI does this, as
# does git checkout under core.autocrlf). One file, passed explicitly, can't drift.
#
# Resolved at load time because the winget package dir is version-stamped. Calling
# the exe by full path, never the bare name, so this function can't recurse into
# itself. `wt fresh` from GlazeWM's Alt+Shift+N bypasses this function entirely
# (wt execs the binary, no shell), so that binding carries --config inline —
# keep the two in step or you get a sometimes-configured editor.
$freshExe = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\sinelaw.fresh-editor_*" -Recurse -Filter fresh.exe -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty FullName

$freshConfig = "$env:USERPROFILE\.glzr\fresh\config.json"

if ($freshExe -and (Test-Path $freshConfig)) {
    function fresh {
        # `fresh pr 123` -> fresh-pr; use `fresh ./pr` to open a file named pr.
        if ($args.Count -and $args[0] -eq 'pr') { $rest = @($args | Select-Object -Skip 1); return fresh-pr @rest }
        & $script:freshExe --config $script:freshConfig @args
    }
}
#endregion

#region fresh-pr  ->  review a Bitbucket PR in Fresh (shareable; usage in the file)
. "$PSScriptRoot\fresh-pr.ps1"
#endregion

#region Aliases
Set-Alias -Name c -Value claude
Set-Alias -Name f -Value fresh
Set-Alias -Name t -Value ttt

# Shadows PowerShell's built-in h -> Get-History. Not ReadOnly, so no
# Remove-Item Alias: dance needed (unlike ls/cat above). Ctrl+R covers history.
Set-Alias -Name h -Value herdr

Set-Alias -Name lg -Value lazygit
Set-Alias -Name ex -Value y
Set-Alias -Name lj -Value lazyjira
Set-Alias -Name e -Value edit
Set-Alias -Name g -Value git
Set-Alias -Name ed -Value edamame

# Microsoft Edit v2.0 (winget) instead of the older System32 edit.exe.
# $editExe is resolved in the $EDITOR region at the top of this file.
if ($editExe) { Set-Alias edit $editExe }
#endregion

#region Terminal cwd tracking  ->  Alt+Enter opens new terminals in this pane's folder
# Records "WT window handle -> $PWD" on every prompt so glazewm/new-terminal.ps1
# can launch the next terminal in the same folder (omarchy-style). All WT windows
# share one WindowsTerminal.exe process, so the window handle — captured via
# GetForegroundWindow at prompt time — is the only reliable key to this pane.
# Must stay below the starship/zoxide regions: it wraps whatever prompt
# function they installed.
if ($env:WT_SESSION) {
    $script:__cwdTrackDir = Join-Path $env:LOCALAPPDATA 'glazewm\term-cwd'
    New-Item -ItemType Directory -Force -Path $script:__cwdTrackDir | Out-Null

    # Compiling these two P/Invokes with Add-Type costs ~445ms on every single
    # shell start — it invokes the C# compiler. Measured (12 interleaved reps,
    # median, net of an empty-pwsh baseline): compile 444ms vs loading a
    # pre-built assembly 145ms. So compile once into a cached DLL next to the
    # term-cwd data and just load it thereafter. This was the largest single
    # cost in the profile.
    if (-not ('GlzrDots.Win32' -as [type])) {
        $__win32Src = @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
'@
        $__win32Asm = Join-Path $env:LOCALAPPDATA 'glazewm\GlzrDots.Win32.dll'
        if (-not (Test-Path $__win32Asm)) {
            # First run on this machine (or after deleting the cache): pay the
            # compile once and write the assembly out for every later shell.
            Add-Type -Namespace GlzrDots -Name Win32 -MemberDefinition $__win32Src -OutputAssembly $__win32Asm
        }
        try {
            Add-Type -Path $__win32Asm -ErrorAction Stop
        } catch {
            # Cache truncated, or built for the wrong runtime. Bin it so the
            # next shell regenerates a good one, then compile in-memory for this
            # session so Alt+Enter never silently breaks. Without the delete, a
            # bad cache would cost every future shell a failed load *plus* the
            # full compile, which is worse than having no cache at all.
            Remove-Item $__win32Asm -Force -ErrorAction SilentlyContinue
            Add-Type -Namespace GlzrDots -Name Win32 -MemberDefinition $__win32Src
        }
    }

    # Cache pid -> is-it-WindowsTerminal so the common case is one Win32 call.
    $script:__wtPidCache = @{}
    $script:__cwdTrackPrevPrompt = $function:prompt

    function prompt {
        $prevSuccess = $global:?
        $prevExitCode = $global:LASTEXITCODE
        try {
            $hwnd = [GlzrDots.Win32]::GetForegroundWindow()
            $wpid = 0u
            [GlzrDots.Win32]::GetWindowThreadProcessId($hwnd, [ref]$wpid) | Out-Null
            if ($wpid) {
                if (-not $script:__wtPidCache.ContainsKey($wpid)) {
                    $script:__wtPidCache[$wpid] =
                        (Get-Process -Id $wpid -ErrorAction SilentlyContinue).ProcessName -eq 'WindowsTerminal'
                }
                if ($script:__wtPidCache[$wpid]) {
                    [IO.File]::WriteAllText(
                        (Join-Path $script:__cwdTrackDir "$([int64]$hwnd).txt"), $PWD.Path)
                }
            }
        } catch { }
        # Restore $LASTEXITCODE and $? so prompt segments (e.g. starship's
        # character/status modules) still see the user's last command, not our hook.
        $global:LASTEXITCODE = $prevExitCode
        if (-not $prevSuccess) { Write-Error '' -ErrorAction SilentlyContinue }
        & $script:__cwdTrackPrevPrompt
    }
}
#endregion

#region ask  ->  one-shot Claude (haiku) straight into the terminal
# `ask "how do I ..."`        chat mode: no tools, general knowledge, fastest
# `ask -f "what does X do"`   file mode: read-only Read/Glob/Grep over the cwd
# `ask -w "latest X version"` web mode: WebSearch/WebFetch only, slower (~10s)
# `git diff | ask "explain"`  anything piped in is appended as context
# `ask` (no question)         prompts for it raw: any punctuation, no quoting
# `-Raw`                      plain streaming, no glow
#
# Wraps the `claude` CLI rather than the raw API so it reuses the existing
# subscription auth. The speed flags matter: --effort low kills the extended
# thinking block (the single biggest latency win), and the mcp/slash/session
# flags skip startup work that a one-shot question never uses.
#
# Output is buffered and piped through glow because glow can't stream: the
# answer appears all at once, rendered. -Raw streams the markdown source instead.
function ask {
    [CmdletBinding()]
    param(
        [Alias('f')][switch]$Files,
        [Alias('w')][switch]$Web,
        [switch]$Raw,
        [Alias('m')][Parameter(DontShow)][string]$Model = 'haiku',
        [Parameter(ValueFromPipeline, DontShow)][string]$InputObject,
        # Position 0 + remaining args, so `ask what is a hard link` works unquoted
        # and the pipeline/model params never swallow the question.
        [Parameter(Position = 0, ValueFromRemainingArguments)][string[]]$Question
    )
    begin { $piped = [System.Collections.Generic.List[string]]::new() }
    process { if ($PSBoundParameters.ContainsKey('InputObject')) { $piped.Add($InputObject) } }
    end {
        $q = ($Question -join ' ').Trim()
        # Read-Host bypasses the parser, so ' " $ & | ; ( need no quoting
        if (-not $q) { $q = (Read-Host 'ask').Trim() }
        if (-not $q) {
            Write-Host 'usage: ask [-f | -w] [-m <model>] "your question"' -ForegroundColor Yellow
            Write-Host '       -f  search the files in the current folder for the answer' -ForegroundColor DarkGray
            Write-Host '       -w  search the web for the answer' -ForegroundColor DarkGray
            return
        }
        if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
            Write-Host 'claude CLI not found on PATH.' -ForegroundColor Red; return
        }
        if ($piped.Count) { $q = "$q`n`n--- piped input ---`n" + ($piped -join "`n") }

        # Output is rendered as markdown by glow, so markdown is fine (and wanted for commands).
        $terse = 'You are answering at a shell prompt. Be terse: no preamble, no restating the ' +
                 'question, no sign-off. Use markdown where it helps: fenced code blocks for ' +
                 'commands and code, short lists, bold sparingly. Keep the answer to a few lines ' +
                 'unless the question needs more. The user is on Windows 11 with PowerShell 7 ' +
                 'unless they say otherwise.'

        $cmd = @(
            '-p', $q
            '--model', $Model
            '--effort', 'low'
            '--no-session-persistence'
            '--strict-mcp-config'
            '--disable-slash-commands'
            '--output-format', 'stream-json'
            '--include-partial-messages'
            '--verbose'
        )
        if ($Files) {
            $cmd += @(
                '--allowed-tools', 'Read', 'Glob', 'Grep'
                '--disallowed-tools', 'Edit', 'Write', 'Bash', 'WebFetch', 'WebSearch'
                '--append-system-prompt', ($terse + ' Answer from the files in this directory and ' +
                    'cite path:line. If the files do not answer it, say so rather than guessing.')
            )
        } elseif ($Web) {
            $cmd += @(
                '--tools', 'WebSearch,WebFetch'
                '--allowed-tools', 'WebSearch', 'WebFetch'
                '--system-prompt', ($terse + ' Search the web for anything that depends on ' +
                    'current facts and cite the source URL.')
            )
        } else {
            # --tools "" disables every tool, so the default system prompt (all the
            # tool-use scaffolding) is dead weight; replace it outright with --system-prompt.
            $cmd += @('--tools', '', '--system-prompt', $terse)
        }

        # -CommandType Application: skip the glow wrapper function (its .Source is empty).
        $glow = (Get-Command glow -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
        $useGlow = [bool]$glow -and -not $Raw
        $buf = if ($useGlow) { [System.Text.StringBuilder]::new() } else { $null }

        $started = $false
        Write-Host -NoNewline '...' -ForegroundColor DarkGray
        & claude @cmd 2>$null | ForEach-Object {
            if ($_.Length -eq 0 -or $_[0] -ne '{') { return }
            try { $ev = $_ | ConvertFrom-Json } catch { return }
            switch ($ev.type) {
                'stream_event' {
                    $b = $ev.event
                    if ($b.type -eq 'content_block_delta' -and $b.delta.type -eq 'text_delta') {
                        if ($useGlow) { [void]$buf.Append($b.delta.text); return }
                        if (-not $started) { Write-Host -NoNewline "`r   `r"; $started = $true }
                        Write-Host -NoNewline $b.delta.text
                    }
                    elseif ($b.type -eq 'content_block_start' -and $b.content_block.type -eq 'tool_use') {
                        Write-Host -NoNewline "`r   `r"; $started = $true
                        # Only the tool name is known at block start - the arguments arrive
                        # later as input_json_delta fragments, not worth reassembling.
                        Write-Host ("  · {0}" -f $b.content_block.name) -ForegroundColor DarkGray
                    }
                }
                'result' {
                    if (-not $started) { Write-Host -NoNewline "`r   `r" }
                    if ($ev.is_error) { Write-Host $ev.result -ForegroundColor Red }
                }
            }
        }

        if ($useGlow -and $buf.Length) {
            # -w keeps glow's wrap inside the window (it defaults to 80 and its own
            # style adds a 2-col margin); - reads the document from stdin.
            $w = [Math]::Max(40, $Host.UI.RawUI.WindowSize.Width - 2)
            # The console-encoding region sets $OutputEncoding to UTF8 *with* a BOM,
            # which PowerShell writes into any native command's stdin. glow treats
            # those three bytes as document text and prints a stray U+FEFF before the
            # first word. Swap in a BOM-less encoder just for this pipe.
            $prevOut = $OutputEncoding
            $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
            try { $buf.ToString() | & $glow -s auto -w $w - }
            finally { $OutputEncoding = $prevOut }
        } else {
            Write-Host ''
        }
    }
}
#endregion
