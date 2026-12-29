# -----------------------------------------------------------------------------
# mock-tool.ps1 - the Windows form of tests/mocks/bin/mock-tool.sh: a stand-in
# for kubectl, helm, docker and az in the tests. kubectl.cmd, helm.cmd,
# docker.cmd and az.cmd next to it start this script. The behaviour and the
# settings (TK_MOCK_LOG, TK_MOCK_MODE, TK_MOCK_STDOUT, TK_MOCK_RULES) are the
# same as there.
# -----------------------------------------------------------------------------
$tool = $env:TK_MOCK_TOOL
$list = @($args | ForEach-Object { [string]$_ })
if ($env:TK_MOCK_LOG) {
    [IO.File]::AppendAllText($env:TK_MOCK_LOG, ((@($tool) + $list) -join "`t") + "`n", (New-Object System.Text.UTF8Encoding($false)))
}
$all = ' ' + ($list -join ' ') + ' '
$first = if ($list.Count -gt 0) { $list[0] } else { '' }
switch ($tool) {
    'kubectl' {
        if ($first -ceq 'config') {
            if ($all.Contains(' current-context ')) { [Console]::Out.WriteLine('mock-context') }
            elseif ($all.Contains(' get-contexts ')) { [Console]::Out.WriteLine('mock-context') }
            elseif ($all.Contains(' view ')) {
                if ($all.Contains('server')) { [Console]::Out.Write('https://mock.invalid:6443') }
                elseif (-not $all.Contains('namespace')) { [Console]::Out.WriteLine('apiVersion: v1') }
            }
            exit 0
        }
        if ($first -ceq 'version') {
            if ($all.Contains('json')) { [Console]::Out.WriteLine('{"clientVersion":{"gitVersion":"v1.36.0"},"serverVersion":{"gitVersion":"v1.36.0"}}') }
            else { [Console]::Out.WriteLine('Client Version: v1.36.0') }
            exit 0
        }
    }
    'helm' { if ($first -ceq 'version') { [Console]::Out.WriteLine('v4.3.3+g0000000'); exit 0 } }
    'docker' { if ($first -ceq 'version' -or $first -ceq '--version') { [Console]::Out.WriteLine('29.0.0'); exit 0 } }
    'az' { if ($first -ceq 'version' -or $first -ceq '--version') { [Console]::Out.WriteLine('{"azure-cli": "2.80.0"}'); exit 0 } }
}
$mode = if ($env:TK_MOCK_MODE) { $env:TK_MOCK_MODE } else { 'ok' }
switch ($mode) {
    'ok' {
        if ($env:TK_MOCK_RULES -and (Test-Path -LiteralPath $env:TK_MOCK_RULES -PathType Leaf)) {
            foreach ($rule in [IO.File]::ReadAllLines($env:TK_MOCK_RULES)) {
                $at = $rule.IndexOf("`t")
                if ($at -lt 1) { continue }
                if ($all.Contains($rule.Substring(0, $at))) {
                    $answer = $rule.Substring($at + 1)
                    if ($answer -ne '') { [Console]::Out.WriteLine($answer.Replace('\t', "`t").Replace('\n', "`n")) }
                    exit 0
                }
            }
        }
        if ($env:TK_MOCK_STDOUT) { [Console]::Out.WriteLine($env:TK_MOCK_STDOUT) }
        exit 0
    }
    'refused' { [Console]::Error.WriteLine('The connection to the server mock.invalid:6443 was refused - did you specify the right host or port?'); exit 1 }
    'forbidden' { [Console]::Error.WriteLine('Error from server (Forbidden): pods is forbidden: User "tester" cannot list resource "pods" in API group "" in the namespace "demo"'); exit 1 }
    'notfound' { [Console]::Error.WriteLine('Error from server (NotFound): pods "missing" not found'); exit 1 }
    'timeout' { [Console]::Error.WriteLine('error: timed out waiting for the condition'); exit 1 }
    'unauthorized' { [Console]::Error.WriteLine('error: You must be logged in to the server (Unauthorized)'); exit 1 }
    default { [Console]::Error.WriteLine("mock-tool: unknown TK_MOCK_MODE $mode"); exit 64 }
}
