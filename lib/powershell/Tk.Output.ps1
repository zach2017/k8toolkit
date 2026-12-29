# =============================================================================
# Tk.Output.ps1 - output formats (table, text, csv, json, yaml, markdown, html).
#
# Mirrors lib/common/tk-format.awk so that Bash and PowerShell print the same
# bytes for the same rows. Data goes to standard output (the pipeline);
# progress and warnings go to standard error.
# =============================================================================

function ConvertTo-TkCamel([string]$Text) {
    $parts = @(($Text.ToLowerInvariant() -replace '[^a-z0-9]+', ' ').Trim() -split ' ' | Where-Object { $_ -ne '' })
    $out = ''
    for ($j = 0; $j -lt $parts.Count; $j++) {
        $w = $parts[$j]
        if ($j -gt 0) { $w = $w.Substring(0, 1).ToUpperInvariant() + $w.Substring(1) }
        $out += $w
    }
    return $out
}
function ConvertTo-TkAge([string]$Text, [long]$Now) {
    if ($Text -eq '') { return '' }
    if ($Text -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}') { return $Text }
    $dt = New-Object DateTime ([int]$Text.Substring(0, 4)), ([int]$Text.Substring(5, 2)), ([int]$Text.Substring(8, 2)), ([int]$Text.Substring(11, 2)), ([int]$Text.Substring(14, 2)), ([int]$Text.Substring(17, 2)), ([DateTimeKind]::Utc)
    $sec = $Now - [long]($dt - (New-Object DateTime 1970, 1, 1, 0, 0, 0, ([DateTimeKind]::Utc))).TotalSeconds
    if ($sec -lt 0) { $sec = 0 }
    if ($sec -lt 120) { return "${sec}s" }
    if ($sec -lt 7200) { return ([string][math]::Floor($sec / 60) + 'm') }
    if ($sec -lt 172800) { return ([string][math]::Floor($sec / 3600) + 'h') }
    return ([string][math]::Floor($sec / 86400) + 'd')
}
function ConvertTo-TkCell([string]$V, [string]$Transform, [long]$Now) {
    if ($Transform -eq '') { return $V }
    if ($Transform -eq 'age') { return (ConvertTo-TkAge $V $Now) }
    if ($Transform -eq 'unq') {
        if ($V -cnotmatch '^".*"$') { return $V }
        return $V.Substring(1, $V.Length - 2).Replace('\"', '"')
    }
    $V = $V -replace ',+$', ''
    if ($Transform -eq 'list') { return $V }
    $parts = @(); if ($V -ne '') { $parts = @($V -split ',') }
    switch ($Transform) {
        'count' { return [string]$parts.Count }
        'ratio' { $a = @($parts | Where-Object { $_ -ceq 'true' }).Count; return "$a/$($parts.Count)" }
        'sum' { $b = 0; foreach ($p in $parts) { $n = 0; [void][long]::TryParse($p, [ref]$n); $b += $n }; return [string]$b }
    }
    return $V
}
function ConvertTo-TkCsvCell([string]$S) {
    if ($S -cmatch '^[=+@]' -or $S -cmatch '^-[^0-9]') { $S = "'" + $S }
    if ($S -cmatch '[",\n\r]' -or $S.StartsWith(' ') -or $S.EndsWith(' ')) { return '"' + $S.Replace('"', '""') + '"' }
    return $S
}
function Get-TkJsonInner([string]$S) { $q = ConvertTo-TkJsonString $S; return $q.Substring(1, $q.Length - 2) }

# Format-TkRows HEADERS LINES : print tab-separated rows in the selected format.
# HEADERS is a comma list such as "NAME,AGE:age".
function Format-TkRows([string]$Headers, [string[]]$Lines) {
    $fmt = [string]$global:TkOpt['output']; if (-not $fmt) { $fmt = 'table' }
    $names = @(); $tfs = @(); $keys = @(); $width = @()
    foreach ($h in $Headers.Split(',')) {
        $p = $h.IndexOf(':')
        if ($p -gt 0) { $names += $h.Substring(0, $p); $tfs += $h.Substring($p + 1) } else { $names += $h; $tfs += '' }
    }
    $ncol = $names.Count
    foreach ($n in $names) { $keys += (ConvertTo-TkCamel $n); $width += $n.Length }
    $now = Get-TkNowEpoch
    $rows = New-Object System.Collections.ArrayList
    foreach ($line in @($Lines)) {
        if ($null -eq $line) { continue }
        $line = $line.TrimEnd("`r")
        if ($line -eq '') { continue }
        $cells = $line.Split("`t")
        $row = New-Object string[] $ncol
        for ($i = 0; $i -lt $ncol; $i++) {
            $v = ''; if ($i -lt $cells.Count) { $v = $cells[$i] }
            $v = $v.Replace('<no value>', '').Replace('<nil>', '')
            $v = ConvertTo-TkCell $v $tfs[$i] $now
            $row[$i] = $v
            if ($v.Length -gt $width[$i]) { $width[$i] = $v.Length }
        }
        [void]$rows.Add($row)
    }
    $meta = $global:TkS.Meta
    $ctx = Get-TkContextName; $ns = Get-TkNsLabel; $time = Get-TkNowIso
    switch ($fmt) {
        { $_ -in 'table', 'text', 'wide' } {
            if ($rows.Count -eq 0) { Write-TkErr 'No resources found.'; return }
            $line = ''
            for ($i = 0; $i -lt $ncol; $i++) { if ($i -lt $ncol - 1) { $line += $names[$i].PadRight($width[$i] + 2) } else { $line += $names[$i] } }
            Write-Output $line
            foreach ($row in $rows) {
                $line = ''
                for ($i = 0; $i -lt $ncol; $i++) { if ($i -lt $ncol - 1) { $line += $row[$i].PadRight($width[$i] + 2) } else { $line += $row[$i] } }
                Write-Output $line.TrimEnd(' ')
            }
        }
        'tsv' { foreach ($row in $rows) { Write-Output ($row -join "`t") } }
        'csv' {
            Write-Output (($names | ForEach-Object { ConvertTo-TkCsvCell $_ }) -join ',')
            foreach ($row in $rows) { Write-Output (($row | ForEach-Object { ConvertTo-TkCsvCell $_ }) -join ',') }
        }
        'json' {
            Write-Output '{'
            Write-Output ('  "script": "' + (Get-TkJsonInner $meta.Name) + '",')
            Write-Output ('  "version": "' + (Get-TkJsonInner $global:TkVersion) + '",')
            Write-Output ('  "timestamp": "' + (Get-TkJsonInner $time) + '",')
            Write-Output ('  "context": "' + (Get-TkJsonInner $ctx) + '",')
            Write-Output ('  "namespace": "' + (Get-TkJsonInner $ns) + '",')
            Write-Output '  "status": "OK",'
            Write-Output ('  "count": ' + $rows.Count + ',')
            if ($rows.Count -eq 0) { Write-Output '  "items": []' }
            else {
                Write-Output '  "items": ['
                for ($r = 0; $r -lt $rows.Count; $r++) {
                    Write-Output '    {'
                    for ($i = 0; $i -lt $ncol; $i++) {
                        $comma = ''; if ($i -lt $ncol - 1) { $comma = ',' }
                        Write-Output ('      "' + $keys[$i] + '": "' + (Get-TkJsonInner $rows[$r][$i]) + '"' + $comma)
                    }
                    $comma = ''; if ($r -lt $rows.Count - 1) { $comma = ',' }
                    Write-Output ('    }' + $comma)
                }
                Write-Output '  ]'
            }
            Write-Output '}'
        }
        'yaml' {
            Write-Output ('script: "' + (Get-TkJsonInner $meta.Name) + '"')
            Write-Output ('version: "' + (Get-TkJsonInner $global:TkVersion) + '"')
            Write-Output ('timestamp: "' + (Get-TkJsonInner $time) + '"')
            Write-Output ('context: "' + (Get-TkJsonInner $ctx) + '"')
            Write-Output ('namespace: "' + (Get-TkJsonInner $ns) + '"')
            Write-Output 'status: "OK"'
            Write-Output ('count: ' + $rows.Count)
            if ($rows.Count -eq 0) { Write-Output 'items: []'; return }
            Write-Output 'items:'
            foreach ($row in $rows) {
                for ($i = 0; $i -lt $ncol; $i++) {
                    $lead = '    '; if ($i -eq 0) { $lead = '  - ' }
                    Write-Output ($lead + $keys[$i] + ': "' + (Get-TkJsonInner $row[$i]) + '"')
                }
            }
        }
        'markdown' {
            Write-Output ('|' + (($names | ForEach-Object { ' ' + $_.Replace('|', '\|') + ' |' }) -join ''))
            Write-Output ('|' + (($names | ForEach-Object { ' --- |' }) -join ''))
            foreach ($row in $rows) { Write-Output ('|' + (($row | ForEach-Object { ' ' + $_.Replace('|', '\|') + ' |' }) -join '')) }
        }
        'html' {
            Write-Output '<!DOCTYPE html>'
            Write-Output '<html lang="en"><head><meta charset="utf-8">'
            Write-Output '<meta name="viewport" content="width=device-width, initial-scale=1">'
            Write-Output ('<title>' + (ConvertTo-TkHtml $meta.Name) + '</title>')
            Write-Output '<style>body{font-family:system-ui,Segoe UI,Arial,sans-serif;margin:1.5rem;color:#161616;background:#fff}'
            Write-Output 'h1{font-size:1.3rem;color:#0f62fe}p.meta{color:#525252;font-size:.9rem}'
            Write-Output 'table{border-collapse:collapse;width:100%}th,td{border:1px solid #c6c6c6;padding:.35rem .6rem;text-align:left;font-size:.9rem}'
            Write-Output 'th{background:#0f62fe;color:#fff}tr:nth-child(even) td{background:#f4f4f4}'
            Write-Output '@media (prefers-color-scheme:dark){body{background:#161616;color:#f4f4f4}td{border-color:#525252}tr:nth-child(even) td{background:#262626}p.meta{color:#c6c6c6}}'
            Write-Output '</style></head><body>'
            Write-Output ('<h1>' + (ConvertTo-TkHtml $meta.Name) + '</h1>')
            Write-Output ('<p class="meta">' + (ConvertTo-TkHtml $meta.Purpose) + '<br>Context: ' + (ConvertTo-TkHtml $ctx) + ' &middot; Namespace: ' + (ConvertTo-TkHtml $ns) + ' &middot; Generated: ' + (ConvertTo-TkHtml $time) + ' &middot; Rows: ' + $rows.Count + '</p>')
            Write-Output '<table><thead><tr>'
            foreach ($n in $names) { Write-Output ('<th>' + (ConvertTo-TkHtml $n) + '</th>') }
            Write-Output '</tr></thead><tbody>'
            foreach ($row in $rows) {
                Write-Output '<tr>'
                foreach ($c in $row) { Write-Output ('<td>' + (ConvertTo-TkHtml $c) + '</td>') }
                Write-Output '</tr>'
            }
            Write-Output '</tbody></table></body></html>'
        }
        default { Write-TkErr "Unsupported output format: $fmt"; exit $global:TkE.Args }
    }
}

# table HEADERS PROBE... : run a probe that prints TSV and format it.
function Invoke-TkTable([string[]]$A) {
    $headers = $A[0]
    $text = Invoke-TkProbe @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        $cls = $global:TkS.Class; if (-not $cls) { $cls = $global:TkE.General }
        Stop-Tk $cls "Could not collect the data (exit $($global:TkS.Rc))."
    }
    Format-TkRows $headers @($text -split "`n")
}
# export-table FILE HEADERS PROBE... : like table, but the result is written to
# FILE (the folder is created). Existing files are kept unless --force is given.
function Invoke-TkExportTable([string[]]$A) {
    $file = $A[0]
    if ((Test-Path -LiteralPath $file) -and -not $global:TkOpt['force']) {
        Stop-Tk $global:TkE.Conflict "The file already exists: $file (use --force to overwrite it)."
    }
    $dir = Split-Path -Parent $file
    if ($dir) { try { [void](New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop) } catch { Stop-Tk $global:TkE.Args "Cannot create the folder: $dir" } }
    $lines = @(Invoke-TkTable @($A | Select-Object -Skip 1))
    $text = ''
    if ($lines.Count -gt 0) { $text = ($lines -join "`n") + "`n" }
    Set-TkFileText $file $text
    Write-Output "Saved: $file"
}
# save-to FILE PROBE... : write the output of a probe to FILE (the folder is
# created). Existing files are kept unless --force is given.
function Invoke-TkSaveTo([string[]]$A) {
    $file = $A[0]
    if ((Test-Path -LiteralPath $file) -and -not $global:TkOpt['force']) {
        Stop-Tk $global:TkE.Conflict "The file already exists: $file (use --force to overwrite it)."
    }
    $dir = Split-Path -Parent $file
    if ($dir) { try { [void](New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop) } catch { Stop-Tk $global:TkE.Args "Cannot create the folder: $dir" } }
    $text = Invoke-TkProbe @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        $cls = $global:TkS.Class; if (-not $cls) { $cls = $global:TkE.General }
        Write-TkKubeHint $cls
        exit $cls
    }
    if ($text -ne '' -and -not $text.EndsWith("`n")) { $text += "`n" }
    Set-TkFileText $file $text
    Write-Output "Saved: $file"
}
function Stop-TkProbeFailed {
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        $cls = $global:TkS.Class; if (-not $cls) { $cls = $global:TkE.General }
        Write-TkKubeHint $cls
        exit $cls
    }
}
# print PROBE... : print the output of a probe; stop the script when it fails.
function Invoke-TkPrint([string[]]$A) {
    $text = Invoke-TkProbe $A
    Stop-TkProbeFailed
    if ($text -ne '') { Write-Output ($text -split "`n") }
}
# print-masked PROBE... : values that look like passwords or tokens become ***
# unless --show-secrets was given.
function Invoke-TkPrintMasked([string[]]$A) {
    $text = Invoke-TkProbe $A
    Stop-TkProbeFailed
    if ($text -eq '') { return }
    if ($global:TkOpt['show-secrets']) {
        Invoke-TkWarn @('--show-secrets: values are printed unmasked. Do not paste this output anywhere.')
        Write-Output ($text -split "`n")
    } else {
        foreach ($l in ($text -split "`n")) { Write-Output (Hide-TkSecrets ($l.TrimEnd("`r"))) }
    }
}
# Hide-TkManifestSecrets LINES : replace the values of Secret objects in a YAML
# manifest stream with *** (see lib/common/tk-redact.awk).
function Hide-TkManifestSecrets([string[]]$Lines) {
    $out = New-Object System.Collections.ArrayList
    $doc = New-Object System.Collections.ArrayList
    $flush = {
        $secret = $false
        foreach ($l in $doc) { if ($l -cmatch '^kind:[ \t]*Secret[ \t]*$') { $secret = $true } }
        $inblock = $false
        foreach ($l in $doc) {
            if ($secret) {
                if ($l -cmatch '^(data|stringData):') { $inblock = $true; [void]$out.Add($l); continue }
                if ($inblock -and $l -cmatch '^[ \t]+[^ \t#-][^:]*:') { [void]$out.Add(($l -replace ':.*$', ': ***')); continue }
                if ($inblock -and $l -cmatch '^[ \t]') { continue }
                if ($inblock -and $l -cnotmatch '^[ \t]' -and $l -ne '') { $inblock = $false }
            }
            [void]$out.Add($l)
        }
        $doc.Clear()
    }
    foreach ($raw in $Lines) {
        $l = ([string]$raw).TrimEnd("`r")
        if ($l -cmatch '^---') { & $flush; [void]$out.Add($l); continue }
        [void]$doc.Add($l)
    }
    & $flush
    return $out
}
# print-redacted PROBE... : print a YAML manifest stream with Secret values hidden.
function Invoke-TkPrintRedacted([string[]]$A) {
    $text = Invoke-TkProbe $A
    Stop-TkProbeFailed
    if ($text -eq '') { return }
    if ($global:TkOpt['show-secrets']) {
        Invoke-TkWarn @('--show-secrets: Secret values are printed. Do not paste this output anywhere.')
        Write-Output ($text -split "`n")
    } else {
        Write-Output (Hide-TkManifestSecrets ($text -split "`n"))
    }
}
# write-to FILE PROBE... : write probe output to a (temporary) file, quietly.
function Invoke-TkWriteTo([string[]]$A) {
    $text = Invoke-TkProbe @($A | Select-Object -Skip 1)
    Stop-TkProbeFailed
    if ($text -ne '' -and -not $text.EndsWith("`n")) { $text += "`n" }
    Set-TkFileText $A[0] $text
}
# Write-TkText TEXT : pass text through, or wrap it for --output json.
function Write-TkText([string]$Text) {
    if ($global:TkOpt['output'] -eq 'json') {
        Write-Output '{'
        Write-Output ('  "script": ' + (ConvertTo-TkJsonString $global:TkS.Meta.Name) + ',')
        Write-Output ('  "version": ' + (ConvertTo-TkJsonString $global:TkVersion) + ',')
        Write-Output ('  "timestamp": ' + (ConvertTo-TkJsonString (Get-TkNowIso)) + ',')
        Write-Output ('  "context": ' + (ConvertTo-TkJsonString (Get-TkContextName)) + ',')
        Write-Output ('  "namespace": ' + (ConvertTo-TkJsonString (Get-TkNsLabel)) + ',')
        Write-Output '  "status": "OK",'
        Write-Output ('  "text": ' + (ConvertTo-TkJsonString $Text))
        Write-Output '}'
    } else { Write-Output ($Text -split "`n") }
}

# Start-Tk MAIN [-Direct] : check dependencies, run the script body, honour
# --output-file, clean up temporary files and exit with the right code.
function Start-Tk {
    param([scriptblock]$Main, [switch]$Direct)
    $deps = @(); if ($global:TkS.Meta.Deps) { $deps = @($global:TkS.Meta.Deps -split ' ' | Where-Object { $_ }) }
    Invoke-TkNeed $deps
    $rc = 0
    try {
        $file = [string]$global:TkOpt['output-file']
        if ($file) {
            $dir = Split-Path -Parent $file
            if ($dir -and -not (Test-Path -LiteralPath $dir -PathType Container)) { Stop-Tk $global:TkE.Args "Folder for --output-file does not exist: $dir" }
            $writer = New-Object System.IO.StreamWriter($file, $false, (New-Object System.Text.UTF8Encoding($false)))
            try {
                $writer.NewLine = "`n"
                & $Main | ForEach-Object { $writer.WriteLine([string]$_) }
            } finally { $writer.Dispose() }
            Write-TkErr "Saved to $file"
        } elseif ($Direct) {
            & $Main
        } else {
            & $Main | ForEach-Object { [string]$_ }
        }
        if ($global:TkS.ContainsKey('ExitCode')) { $rc = [int]$global:TkS.ExitCode }
        if ($rc -eq 0 -and $global:TkOpt['fail-on-warning'] -and $global:TkS.Warnings -gt 0) {
            Write-TkLog 'ERROR' 'Warnings were reported and --fail-on-warning is set.'
            $rc = $global:TkE.Warning
        }
    } catch {
        Write-TkLog 'ERROR' ("Unexpected error: " + $_.Exception.Message)
        Write-TkDebug ($_.ScriptStackTrace)
        $rc = $global:TkE.General
    } finally {
        Remove-TkTmp
    }
    exit $rc
}
