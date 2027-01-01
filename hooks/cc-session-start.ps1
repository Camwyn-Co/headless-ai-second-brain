# Claude Code SessionStart adapter -> Obsidian workflow briefing.
# stdout is injected by Claude Code as session context. Emits, when relevant:
#   - stale site-health audit reminders   (opt-in: only when obsidian-config.json `site_audit.sites` is set)
#   - due-or-overdue Publishing Calendar queue items (opt-in: only when obsidian-config.json `publishing_calendar.path` is set)
#   - Syncthing vault-sync problems       (opt-in: only when obsidian-config.json `syncthing_health.enabled` is true)
#   - a pending Obsidian live-sync queue for the current project, auto-draining it when the vault is reachable
# Read-only w.r.t. the repo. Never fails the session. Prints nothing when all is current.
#
# Wire it up in ~/.claude/settings.json:
#   "hooks": { "SessionStart": [ { "hooks": [ { "type": "command",
#     "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"<HOME>/.agents/hooks/cc-session-start.ps1\"" } ] } ] }

$ErrorActionPreference = 'SilentlyContinue'

try {
    $raw = [Console]::In.ReadToEnd()
    $payload = if ($raw) { $raw | ConvertFrom-Json } else { $null }

    # Don't re-brief on every compaction.
    if ($payload -and $payload.source -eq 'compact') { exit 0 }

    $cwd = if ($payload -and $payload.cwd) { [string]$payload.cwd } else { (Get-Location).Path }

    # --- Resolve vault path: $env:OBSIDIAN_VAULT_PATH, then config `vault_path`. ---
    $cfgPath = Join-Path $HOME '.agents\obsidian-config.json'
    $cfg = $null
    if (Test-Path $cfgPath) { $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json }
    $vault = $env:OBSIDIAN_VAULT_PATH
    if (-not $vault -and $cfg -and $cfg.vault_path) { $vault = [string]$cfg.vault_path }

    $lines = New-Object System.Collections.Generic.List[string]

    # --- 1. Site-audit cadence check (opt-in via config `site_audit`) ---
    if ($cfg -and $cfg.site_audit -and $cfg.site_audit.sites -and $vault) {
        $reportsRel = if ($cfg.site_audit.reports_dir) { $cfg.site_audit.reports_dir } else { 'Areas/Audits' }
        $cadence = if ($cfg.site_audit.cadence_days) { [int]$cfg.site_audit.cadence_days } else { 7 }
        $auditDir = Join-Path $vault ($reportsRel -replace '/', '\')
        if (Test-Path $auditDir) {
            $stale = New-Object System.Collections.Generic.List[string]
            foreach ($prop in $cfg.site_audit.sites.PSObject.Properties) {
                $domain = $prop.Name; $slug = [string]$prop.Value
                $newest = Get-ChildItem -Path $auditDir -Filter "*-$slug-site-health-report.md" -ErrorAction SilentlyContinue |
                    Sort-Object Name -Descending | Select-Object -First 1
                $age = $null
                if ($newest -and $newest.BaseName -match '^(\d{4}-\d{2}-\d{2})') {
                    try { $age = (New-TimeSpan -Start ([datetime]$Matches[1]) -End (Get-Date)).Days } catch {}
                }
                if ($null -eq $age) { $stale.Add("$domain (no report found)") }
                elseif ($age -gt $cadence) { $stale.Add("$domain (last audited ${age}d ago)") }
            }
            if ($stale.Count -gt 0) {
                $lines.Add("STALE SITE AUDITS - re-run the site-health audit for:")
                foreach ($s in $stale) { $lines.Add("  - $s") }
            }
        }
    }

    # --- 2. Publishing Calendar due-check (opt-in via config `publishing_calendar.path`) ---
    if ($cfg -and $cfg.publishing_calendar -and $cfg.publishing_calendar.path -and $vault) {
        $calRel = [string]$cfg.publishing_calendar.path
        $calPath = Join-Path $vault ($calRel -replace '/', '\')
        if (Test-Path $calPath) {
            $today = Get-Date -Format 'yyyy-MM-dd'
            $dueRows = New-Object System.Collections.Generic.List[string]
            $calLines = Get-Content $calPath
            foreach ($line in $calLines) {
                # Table rows look like: | **Tue, Sep 15, 2026** | window | **Title** | archetype | home | Status | coverage |
                if ($line -match '^\|\s*\*\*([A-Za-z]{3}),\s*([A-Za-z]{3})\s+(\d{1,2}),\s*(\d{4})\*\*\s*\|.*\|\s*\*\*([^*]+)\*\*\s*\|') {
                    $monAbbr = $Matches[2]; $day = [int]$Matches[3]; $year = [int]$Matches[4]; $title = $Matches[5]
                    if ($line -match '✅|Published') { continue }
                    $rowDate = $null
                    try { $rowDate = [datetime]::ParseExact("$monAbbr $day $year", 'MMM d yyyy', $null) } catch {}
                    if ($rowDate -and $rowDate.ToString('yyyy-MM-dd') -le $today) {
                        $dueRows.Add("$title (was due $($rowDate.ToString('yyyy-MM-dd')))")
                    }
                }
            }
            if ($dueRows.Count -gt 0) {
                $lines.Add("PUBLISHING CALENDAR - due or overdue, not yet marked Published:")
                foreach ($r in $dueRows) { $lines.Add("  - $r") }
            }
        }
    }

    # --- 3. Syncthing vault-sync health (opt-in: only when obsidian-config.json `syncthing_health.enabled` is true) ---
    # For setups where Syncthing to a remote peer is what keeps the local vault current.
    # Silent when healthy; 3s timeouts so it never stalls a session.
    if ($cfg -and $cfg.syncthing_health -and $cfg.syncthing_health.enabled) {
        $stCfg = Join-Path $env:LOCALAPPDATA 'Syncthing\config.xml'
        $peerName = if ($cfg.syncthing_health.peer_name) { [string]$cfg.syncthing_health.peer_name } else { 'vault-server' }
        # Vault note with your sync troubleshooting steps; appended to problem messages when set.
        $runbookHint = if ($cfg.syncthing_health.runbook) { " (see $([string]$cfg.syncthing_health.runbook))" } else { '' }
        $problems = New-Object System.Collections.Generic.List[string]
        $key = $null; $addr = '127.0.0.1:8384'; $scheme = 'https'
        if (Test-Path $stCfg) {
            try {
                [xml]$x = Get-Content $stCfg -Raw
                $key = [string]$x.configuration.gui.apikey
                if ($x.configuration.gui.address) { $addr = [string]$x.configuration.gui.address }
                if ($x.configuration.gui.tls -eq 'false') { $scheme = 'http' }
            } catch {}
        }
        function Get-StJson($path) {
            # curl.exe -k: the local GUI cert is self-signed, and Windows PowerShell 5.1 has no -SkipCertificateCheck.
            $out = & curl.exe -sk --max-time 3 -H "X-API-Key: $key" "${scheme}://$addr$path" 2>$null
            if ($LASTEXITCODE -ne 0 -or -not $out) { return $null }
            try { return ($out -join "`n") | ConvertFrom-Json } catch { return $null }
        }
        if (-not $key) {
            $problems.Add("Syncthing config/API key not found at $stCfg - cannot check vault sync.")
        } else {
            $conns = Get-StJson '/rest/system/connections'
            if (-not $conns) {
                $problems.Add("Syncthing is not responding on $addr - the laptop vault is NOT syncing. Start the 'Syncthing' scheduled task.")
            } else {
                $devs = Get-StJson '/rest/config/devices'
                $peer = @($devs) | Where-Object { $_.name -eq $peerName } | Select-Object -First 1
                if (-not $peer) {
                    $problems.Add("Syncthing has no device named '$peerName' - check peer_name in obsidian-config.json.")
                } else {
                    $c = $conns.connections.($peer.deviceID)
                    if (-not $c -or -not $c.connected) {
                        $problems.Add("Syncthing peer '$peerName' is DISCONNECTED - vault changes are not flowing either way. Check that port 22000 TCP+UDP is open on the peer's host and any cloud firewall in front of it$runbookHint.")
                    }
                }
                # Pipe through ForEach-Object: Windows PowerShell 5.1 hands back the JSON array as one object.
                foreach ($f in @(Get-StJson '/rest/config/folders' | ForEach-Object { $_ })) {
                    if (-not $f -or $f.paused) { if ($f -and $f.paused) { $problems.Add("Syncthing folder '$($f.label)' is PAUSED.") }; continue }
                    $s = Get-StJson "/rest/db/status?folder=$($f.id)"
                    if (-not $s) { continue }
                    if ($s.state -eq 'error' -or $s.errors -gt 0 -or $s.pullErrors -gt 0) {
                        $problems.Add("Syncthing folder '$($f.label)': state=$($s.state), errors=$($s.errors + $s.pullErrors) - $($s.error)")
                    } elseif ($s.state -eq 'idle' -and $s.needTotalItems -gt 0) {
                        $problems.Add("Syncthing folder '$($f.label)': idle but still needs $($s.needTotalItems) item(s) from the peer.")
                    }
                }
            }
        }
        if ($problems.Count -gt 0) {
            $lines.Add("VAULT SYNC (Syncthing) - problem:")
            foreach ($p in $problems) { $lines.Add("  - $p") }
        }
    }

    # --- 4. Pending Obsidian live-sync queue for this project ---
    $queuePath = Join-Path $cwd '.agents\pending-sync.json'
    if (Test-Path $queuePath) {
        $q = Get-Content $queuePath -Raw | ConvertFrom-Json
        $n = @($q).Count
        if ($n -gt 0) {
            $flushDisabled = $cfg -and $cfg.auto_sync -and ($cfg.auto_sync.flush_on_session_start -eq $false)
            $syncCli = Join-Path $HOME '.agents\bin\obsidian-sync.ps1'
            if (-not $flushDisabled -and $vault -and (Test-Path $vault) -and (Test-Path $syncCli)) {
                # Auto-drain into the vault Worklog. Non-blocking; append-only.
                & powershell -NoProfile -ExecutionPolicy Bypass -File $syncCli flush $cwd *> $null
                $after = 0
                try { $after = @(Get-Content $queuePath -Raw | ConvertFrom-Json).Count } catch {}
                if ($after -eq 0) {
                    $lines.Add("OBSIDIAN LIVE-SYNC: auto-drained $n queued milestone(s) into the vault Worklog on session start.")
                } else {
                    # Name any target folders that don't exist: the usual cause is a repo name with no vault home
                    $missing = @()
                    try {
                        $missing = @(@(Get-Content $queuePath -Raw | ConvertFrom-Json) |
                            ForEach-Object { [string]$_.target_path } | Where-Object { $_ } | Sort-Object -Unique |
                            Where-Object { -not (Test-Path (Join-Path $vault ((Split-Path $_ -Parent) -replace '/', '\'))) })
                    } catch {}
                    if ($missing.Count -gt 0) {
                        $repoName = Split-Path $cwd -Leaf
                        $lines.Add("OBSIDIAN LIVE-SYNC: $after of $n milestone(s) stuck - vault folder missing for: $($missing -join ', '). Do NOT create it. Find this venture's existing home in the vault (often under Areas/), confirm it with the user, then add `"$repoName`": `"<vault folder>`" to project_aliases in ~/.agents/obsidian-config.json and fix target_path in .agents/pending-sync.json.")
                    } else {
                        $lines.Add("OBSIDIAN LIVE-SYNC: $after of $n milestone(s) still queued after auto-flush - run /obsidian-flush or the obsidian-auto-sync skill.")
                    }
                }
            } else {
                $lines.Add("OBSIDIAN LIVE-SYNC: $n milestone(s) queued in .agents/pending-sync.json - vault unreachable; drain via the obsidian-auto-sync skill (etag-safe) or /obsidian-flush.")
            }
        }
    }

    if ($lines.Count -gt 0) {
        Write-Output "== Obsidian workflow briefing =="
        $lines | ForEach-Object { Write-Output $_ }
    }
} catch {
    exit 0
}

exit 0
