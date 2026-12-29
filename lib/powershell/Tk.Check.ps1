# =============================================================================
# Tk.Check.ps1 - the check / diagnose / report framework.
#
# A report is a list of checks. Each check runs a read-only probe and compares
# the result with a rule. Results are PASS, FAIL, WARN, SKIP, INFO or UNKNOWN
# (UNKNOWN = "could not look", for example no permission; never counted as a
# failure of the component itself). Diagnostics never change resources.
# =============================================================================

function Test-TkRText {
    $f = [string]$global:TkOpt['output']
    return (-not $f -or $f -eq 'text' -or $f -eq 'table')
}
function Write-TkR([string]$Text) { if (Test-TkRText) { Write-Output $Text } }
function Get-TkFlat([string]$Text) { if ($null -eq $Text) { return '' }; return ($Text -replace "[`t`r`n]", ' ') }
function Add-TkR([string]$Status, [string]$Title, [string]$Evidence, [string]$Message, [string]$Hints) {
    if (-not $global:TkS.R.ContainsKey('Rows')) { return }          # used outside a report: nothing to record
    [void]$global:TkS.R.Rows.Add(@{ Status = $Status; Title = (Get-TkFlat $Title); Evidence = (Get-TkFlat $Evidence); Message = (Get-TkFlat $Message); Hints = (Get-TkFlat $Hints) })
}
function Start-TkReport([string]$Title) {
    $global:TkS.R = @{
        Title = $Title; Rows = (New-Object System.Collections.ArrayList); Fields = (New-Object System.Collections.ArrayList)
        Metrics = (New-Object System.Collections.ArrayList)
        Pass = 0; Fail = 0; Warn = 0; Skip = 0; Info = 0; Unknown = 0; Code = 0
    }
    Write-TkR '============================================================'
    Write-TkR $Title.ToUpperInvariant()
    Write-TkR '============================================================'
    Write-TkR ''
}
# report TITLE  : start a report that needs the cluster (exit 4 when unreachable).
# lreport TITLE : start a report about the local machine only.
function Invoke-TkReport([string[]]$A) {
    Start-TkReport ($A -join ' ')
    Invoke-TkField @('Context', (Get-TkContextName))
    [void](Invoke-TkProbe @('k', 'version', '-o', 'json'))
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        Stop-Tk $global:TkS.Class 'Cannot reach the cluster, so nothing could be checked. This says nothing about the health of the workloads.'
    }
}
function Invoke-TkLreport([string[]]$A) { Start-TkReport ($A -join ' ') }
function Invoke-TkField([string[]]$A) {
    [void]$global:TkS.R.Fields.Add(@($A[0], (Get-TkFlat $A[1])))
    if (Test-TkRText) { Write-Output ('{0,-13} {1}' -f $A[0], $A[1]) }
}
function Invoke-TkSection([string[]]$A) { Write-TkR ''; Write-TkR ("--- " + ($A -join ' ') + " ---") }
function Write-TkRBlock([string]$Label, [string]$Text, [int]$Max = 8) {
    if (-not $Text) { return }
    Write-TkR ''
    Write-TkR $Label
    $n = 0
    foreach ($line in ($Text -split "`r?`n")) {
        $n++
        if ($n -gt $Max) { Write-TkR '  ...'; break }
        Write-TkR "  $line"
    }
}
function Write-TkRHints([string]$Hints) {
    if (-not $Hints) { return }
    Write-TkR ''
    Write-TkR 'Suggested verification'
    foreach ($h in ($Hints -split ' ')) { if ($h) { Write-TkR "  $h" } }
}
function Invoke-TkPass([string[]]$A) { $global:TkS.R.Pass++; Write-TkR "[PASS] $($A[0])"; $e = ''; if ($A.Count -gt 1) { $e = $A[1] }; Add-TkR 'PASS' $A[0] $e '' '' }
function Invoke-TkInfoline([string[]]$A) {
    $global:TkS.R.Info++
    $v = ''; if ($A.Count -gt 1) { $v = $A[1] }
    if ($v) { Write-TkR "[INFO] $($A[0]): $v" } else { Write-TkR "[INFO] $($A[0])" }
    Add-TkR 'INFO' $A[0] $v '' ''
}
function Invoke-TkSkip([string[]]$A) {
    $global:TkS.R.Skip++
    $v = ''; if ($A.Count -gt 1) { $v = $A[1] }
    if ($v) { Write-TkR "[SKIP] $($A[0]) - $v" } else { Write-TkR "[SKIP] $($A[0])" }
    Add-TkR 'SKIP' $A[0] '' $v ''
}
function Invoke-TkUnknown([string[]]$A) {
    $global:TkS.R.Unknown++
    $v = ''; if ($A.Count -gt 1) { $v = $A[1] }
    if ($v) { Write-TkR "[UNKNOWN] $($A[0]) - $v" } else { Write-TkR "[UNKNOWN] $($A[0])" }
    Add-TkR 'UNKNOWN' $A[0] '' $v ''
}
# failed TITLE CODE MESSAGE HINTS [EVIDENCE]
function Invoke-TkFailed([string[]]$A) {
    $global:TkS.R.Fail++
    $code = $global:TkE.Health; if ($A.Count -gt 1 -and $A[1]) { $code = [int]$A[1] }
    if ($global:TkS.R.Code -eq 0) { $global:TkS.R.Code = $code }
    $msg = ''; if ($A.Count -gt 2) { $msg = $A[2] }; $hints = ''; if ($A.Count -gt 3) { $hints = $A[3] }; $ev = ''; if ($A.Count -gt 4) { $ev = $A[4] }
    Write-TkR ''; Write-TkR "[FAIL] $($A[0])"
    Write-TkRBlock 'Observed evidence' $ev; Write-TkRBlock 'What this means' $msg; Write-TkRHints $hints
    Write-TkR ''
    Add-TkR 'FAIL' $A[0] $ev $msg $hints
}
function Invoke-TkWarned([string[]]$A) {
    $global:TkS.R.Warn++
    $msg = ''; if ($A.Count -gt 2) { $msg = $A[2] }; $hints = ''; if ($A.Count -gt 3) { $hints = $A[3] }; $ev = ''; if ($A.Count -gt 4) { $ev = $A[4] }
    Write-TkR ''; Write-TkR "[WARN] $($A[0])"
    Write-TkRBlock 'Observed evidence' $ev; Write-TkRBlock 'What this means' $msg; Write-TkRHints $hints
    Write-TkR ''
    Add-TkR 'WARN' $A[0] $ev $msg $hints
}
function Test-TkRule([string]$Rule, [string]$Expect, [string]$Out, [int]$Rc) {
    $o = $Out.Trim()
    switch ($Rule) {
        'ok' { return ($Rc -eq 0) }
        'fail' { return ($Rc -ne 0) }
        'nonempty' { return ($Rc -eq 0 -and $o -ne '') }
        'empty' { return ($Rc -eq 0 -and $o -eq '') }
        'eq' { return ($Rc -eq 0 -and $o -ceq $Expect) }
        'ne' { return ($Rc -eq 0 -and $o -cne $Expect) }
        'match' { return ($Rc -eq 0 -and [regex]::IsMatch($o, $Expect, [System.Text.RegularExpressions.RegexOptions]::Multiline)) }
        'nomatch' { return ($Rc -eq 0 -and -not [regex]::IsMatch($o, $Expect, [System.Text.RegularExpressions.RegexOptions]::Multiline)) }
        { $_ -in 'ge', 'le', 'gt', 'lt' } {
            if ($Rc -ne 0 -or $o -cnotmatch '^[0-9]+$') { return $false }
            $n = [long]$o; $e = [long]$Expect
            switch ($Rule) { 'ge' { return ($n -ge $e) } 'le' { return ($n -le $e) } 'gt' { return ($n -gt $e) } 'lt' { return ($n -lt $e) } }
        }
        { $_ -in 'lines-ge', 'lines-le', 'lines-eq' } {
            if ($Rc -ne 0) { return $false }
            $n = @($o -split "`n" | Where-Object { $_.Trim() -ne '' }).Count; $e = [int]$Expect
            switch ($Rule) { 'lines-ge' { return ($n -ge $e) } 'lines-le' { return ($n -le $e) } 'lines-eq' { return ($n -eq $e) } }
        }
        default { Stop-Tk $global:TkE.General "Library error: unknown check rule '$Rule'." }
    }
    return $false
}
# check TITLE RULE EXPECT CODE MESSAGE HINTS PROBE...
function Invoke-TkCheckCore([string]$Severity, [string[]]$A) {
    $title = $A[0]; $rule = $A[1]; $expect = $A[2]; $code = $A[3]; $msg = $A[4]; $hints = $A[5]
    $probe = @($A | Select-Object -Skip 6)
    $out = Invoke-TkProbe $probe
    $t = $global:TkE
    # "Could not look" is different from "looked and it is broken".
    if ($global:TkS.Rc -ne 0 -and $rule -ne 'fail') {
        if ($global:TkS.Class -eq $t.Perm) { Invoke-TkUnknown @($title, 'not permitted to read this (run check-user-permission)'); return }
        if ($global:TkS.Class -eq $t.Auth) { Invoke-TkUnknown @($title, 'sign-in required'); return }
        if ($global:TkS.Class -eq $t.Cluster) { Invoke-TkUnknown @($title, 'the cluster did not answer'); return }
        if ($global:TkS.Class -eq $t.Dep) { $second = ''; if ($probe.Count -gt 1) { $second = $probe[1] }; Invoke-TkSkip @($title, "required tool is not installed: $($probe[0]) $second"); return }
    }
    if (Test-TkRule $rule $expect $out $global:TkS.Rc) { Invoke-TkPass @($title, $out); return }
    $evidence = $out
    if (-not $evidence) { $evidence = $global:TkS.Err }
    if (-not $evidence) { $evidence = "(no output; exit code $($global:TkS.Rc))" }
    if ($Severity -eq 'warn') { Invoke-TkWarned @($title, $code, $msg, $hints, $evidence) }
    else { Invoke-TkFailed @($title, $code, $msg, $hints, $evidence) }
}
function Invoke-TkCheck([string[]]$A) { Invoke-TkCheckCore 'fail' $A }
function Invoke-TkWcheck([string[]]$A) { Invoke-TkCheckCore 'warn' $A }
# show LABEL PROBE... : report a value without judging it.
function Invoke-TkShow([string[]]$A) {
    $label = $A[0]
    $out = (Invoke-TkProbe @($A | Select-Object -Skip 1)).Trim()
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.Perm) { Invoke-TkUnknown @($label, 'not permitted to read this') }
        elseif ($global:TkS.Class -eq $global:TkE.Dep) { Invoke-TkSkip @($label, 'required tool is not installed') }
        else { Invoke-TkUnknown @($label, 'unavailable') }
        return
    }
    if (-not $out) { $out = '(none)' }
    if ($out.Contains("`n")) {
        $global:TkS.R.Info++
        Write-TkR "[INFO] $label"; Write-TkRBlock '' $out
        Add-TkR 'INFO' $label $out '' ''
    } else { Invoke-TkInfoline @($label, $out) }
}
# stat LABEL KEY PROBE... : report a number (or short value) and record it under
# "metrics" in the JSON output.
function Invoke-TkStat([string[]]$A) {
    $label = $A[0]; $key = $A[1]
    $out = (Invoke-TkProbe @($A | Select-Object -Skip 2)).Trim()
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.Perm) { Invoke-TkUnknown @($label, 'not permitted to read this') }
        elseif ($global:TkS.Class -eq $global:TkE.NotFound) { Invoke-TkUnknown @($label, 'not available in this cluster') }
        else { Invoke-TkUnknown @($label, 'unavailable') }
        [void]$global:TkS.R.Metrics.Add(@($key, $null))
        return
    }
    [void]$global:TkS.R.Metrics.Add(@($key, $out))
    Invoke-TkInfoline @($label, $out)
}
# evidence LABEL PROBE... : print the probe output as an evidence block.
function Invoke-TkEvidence([string[]]$A) {
    $label = $A[0]
    $out = Invoke-TkProbe @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0 -and -not $out) { $e = $global:TkS.Err; if (-not $e) { $e = "exit $($global:TkS.Rc)" }; $out = "(unavailable: $e)" }
    if (-not $out) { $out = '(nothing found)' }
    Write-TkRBlock $label $out 25
    Add-TkR 'INFO' $label $out '' ''
}

# --- Error catalog (lib/common/error-catalog.tsv) ---------------------------------------
function Get-TkCatalogFile { return [IO.Path]::Combine($global:TkCommonDir, 'error-catalog.tsv') }
function Get-TkCatalog {
    $rows = @()
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'error-catalog.tsv'))) {
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        $c = $line.Split("`t")
        if ($c.Count -lt 9 -or $c[0] -eq 'id') { continue }
        $rows += , $c
    }
    return $rows
}
function Write-TkCatalogEntry([string[]]$C, [string]$Evidence) {
    Write-TkR ''
    Write-TkR "[FOUND] $($C[2])  ($($C[0]))"
    if ($Evidence) { Write-TkRBlock 'Observed evidence (confirmed)' $Evidence }
    Write-TkR ''; Write-TkR 'Plain-language explanation'; Write-TkR "  $($C[3])"
    Write-TkR ''; Write-TkR 'Likely causes (possibilities, not confirmed)'
    foreach ($i in $C[4].Split(';')) { if ($i.Trim()) { Write-TkR "  - $($i.Trim())" } }
    Write-TkR ''; Write-TkR 'Verification commands'
    foreach ($i in $C[5].Split(';')) { if ($i.Trim()) { Write-TkR "  $($i.Trim())" } }
    Write-TkR ''; Write-TkR 'Recommended corrective actions (not applied automatically)'
    foreach ($i in $C[6].Split(';')) { if ($i.Trim()) { Write-TkR "  - $($i.Trim())" } }
    Write-TkR ''; Write-TkR 'Related scripts'; Write-TkR "  $($C[7])"
    Write-TkR ''; Write-TkR 'Documentation'
    foreach ($i in ($C[8] -split ' ')) { if ($i) { Write-TkR "  $i" } }
}
# Find-TkCatalog TEXT : explain every known problem found in TEXT.
function Find-TkCatalog([string]$Text) {
    $global:TkS.CatalogHits = 0
    if (-not $Text) { return }
    $lines = $Text -split "`r?`n"
    foreach ($c in (Get-TkCatalog)) {
        $rx = New-Object regex ($c[1], [Text.RegularExpressions.RegexOptions]::IgnoreCase)
        $hits = @($lines | Where-Object { $rx.IsMatch($_) } | Select-Object -First 3)
        if ($hits.Count -eq 0) { continue }
        $global:TkS.CatalogHits++
        $ev = $hits -join "`n"
        if ($global:TkS.R.ContainsKey('Rows')) { $global:TkS.R.Warn++; Add-TkR 'WARN' $c[2] $ev $c[3] $c[7] }
        Write-TkCatalogEntry $c $ev
    }
}
# Every catalog entry as "id<TAB>title<TAB>related scripts".
function Invoke-TkCatalogList {
    foreach ($c in (Get-TkCatalog)) { Write-Output "$($c[0])`t$($c[2])`t$($c[7])" }
}
# catalog PROBE... : run a probe and explain known problems in its output.
function Invoke-TkCatalog([string[]]$A) {
    $out = Invoke-TkProbe $A
    Find-TkCatalog ($out + "`n" + $global:TkS.Err)
}
function Invoke-TkExplainError([string[]]$A) {
    foreach ($c in (Get-TkCatalog)) { if ($c[0] -ceq $A[0]) { Write-TkCatalogEntry $c ''; return } }
    Stop-Tk $global:TkE.NotFound "No catalog entry named '$($A[0])'. Run summarize-errors --list to see all entries."
}

# --- Finishing a report -------------------------------------------------------------------
function Get-TkRStatus { $r = $global:TkS.R; if ($r.Fail -gt 0) { 'FAIL' } elseif ($r.Warn -gt 0) { 'WARNING' } else { 'PASS' } }
function ConvertTo-TkJsonArray([string[]]$Items) {
    $q = @($Items | Where-Object { $_ } | ForEach-Object { ConvertTo-TkJsonString $_ })
    return '[' + ($q -join ', ') + ']'
}
function Get-TkRJson {
    $r = $global:TkS.R
    $o = New-Object System.Collections.ArrayList
    [void]$o.Add('{')
    [void]$o.Add('  "script": ' + (ConvertTo-TkJsonString $global:TkS.Meta.Name) + ',')
    [void]$o.Add('  "version": ' + (ConvertTo-TkJsonString $global:TkVersion) + ',')
    [void]$o.Add('  "timestamp": ' + (ConvertTo-TkJsonString (Get-TkNowIso)) + ',')
    [void]$o.Add('  "context": ' + (ConvertTo-TkJsonString (Get-TkContextName)) + ',')
    [void]$o.Add('  "namespace": ' + (ConvertTo-TkJsonString (Get-TkNsLabel)) + ',')
    [void]$o.Add('  "title": ' + (ConvertTo-TkJsonString $r.Title) + ',')
    [void]$o.Add('  "status": "' + (Get-TkRStatus) + '",')
    [void]$o.Add(('  "summary": {{"pass": {0}, "fail": {1}, "warn": {2}, "skip": {3}, "unknown": {4}, "info": {5}}},' -f $r.Pass, $r.Fail, $r.Warn, $r.Skip, $r.Unknown, $r.Info))
    $f = @($r.Fields | ForEach-Object { (ConvertTo-TkJsonString $_[0]) + ': ' + (ConvertTo-TkJsonString $_[1]) })
    [void]$o.Add('  "fields": {' + ($f -join ', ') + '},')
    $mt = @($r.Metrics | ForEach-Object {
        if ($null -eq $_[1] -or $_[1] -eq '') { (ConvertTo-TkJsonString $_[0]) + ': null' }
        elseif ($_[1] -cmatch '^[0-9]+$') { (ConvertTo-TkJsonString $_[0]) + ': ' + [string][long]$_[1] }
        else { (ConvertTo-TkJsonString $_[0]) + ': ' + (ConvertTo-TkJsonString $_[1]) }
    })
    [void]$o.Add('  "metrics": {' + ($mt -join ', ') + '},')
    $checks = @($r.Rows | ForEach-Object {
        '    {"name": ' + (ConvertTo-TkJsonString $_.Title) + ', "status": "' + $_.Status + '", "evidence": ' + (ConvertTo-TkJsonString $_.Evidence) + ', "message": ' + (ConvertTo-TkJsonString $_.Message) + ', "suggestions": ' + (ConvertTo-TkJsonArray @($_.Hints -split ' ')) + '}'
    })
    if ($checks.Count -eq 0) { [void]$o.Add('  "checks": [],') }
    else { [void]$o.Add('  "checks": ['); [void]$o.Add($checks -join ",`n"); [void]$o.Add('  ],') }
    $warn = @($r.Rows | Where-Object { $_.Status -eq 'WARN' } | ForEach-Object { if ($_.Message) { "$($_.Title): $($_.Message)" } else { $_.Title } })
    $err = @($r.Rows | Where-Object { $_.Status -eq 'FAIL' } | ForEach-Object { if ($_.Message) { "$($_.Title): $($_.Message)" } else { $_.Title } })
    $rec = New-Object System.Collections.ArrayList
    foreach ($row in $r.Rows) { foreach ($h in ($row.Hints -split ' ')) { if ($h -and -not $rec.Contains($h)) { [void]$rec.Add($h) } } }
    [void]$o.Add('  "warnings": ' + (ConvertTo-TkJsonArray $warn) + ',')
    [void]$o.Add('  "errors": ' + (ConvertTo-TkJsonArray $err) + ',')
    [void]$o.Add('  "recommendations": ' + (ConvertTo-TkJsonArray @($rec)) + ',')
    [void]$o.Add('  "resourcesChanged": false')
    [void]$o.Add('}')
    return (($o -join "`n") -split "`n")
}
# endreport : print the summary (or the machine-readable document) and set the
# exit code: first failing check's code, 20 for promoted warnings.
function Invoke-TkEndreport([string[]]$A) {
    $r = $global:TkS.R
    if (Test-TkRText) {
        Write-Output ''
        Write-Output '------------------------------------------------------------'
        Write-Output ("Result: {0}   (pass {1}, fail {2}, warn {3}, skip {4}, unknown {5})" -f (Get-TkRStatus), $r.Pass, $r.Fail, $r.Warn, $r.Skip, $r.Unknown)
        if ($r.Unknown -gt 0) { Write-Output 'UNKNOWN means the check could not look (permissions or managed component); it is not a failure.' }
        Write-Output 'No resources were changed.'
        Write-Output '============================================================'
    } else {
        $fmt = [string]$global:TkOpt['output']
        if ($fmt -eq 'json') { Write-Output (Get-TkRJson) }
        elseif ($fmt -eq 'yaml') { Write-Output '# YAML 1.2 (JSON-compatible flow style)'; Write-Output (Get-TkRJson) }
        else {
            $lines = @($r.Rows | ForEach-Object { ($_.Status, $_.Title, $_.Evidence, $_.Message, $_.Hints) -join "`t" })
            Format-TkRows 'STATUS,CHECK,EVIDENCE,MESSAGE,SUGGESTIONS' $lines
        }
    }
    $rc = 0
    if ($r.Fail -gt 0) { $rc = $r.Code }
    elseif ($r.Warn -gt 0 -and $global:TkOpt['fail-on-warning']) { $rc = $global:TkE.Warning }
    $global:TkS.ExitCode = $rc
}
