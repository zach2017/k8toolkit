# -----------------------------------------------------------------------------
# Batch.Tests.ps1 - the .bat entry points on Windows: they must pass every
# argument (also with spaces) and the exit code through unchanged, and work
# from any folder. These tests are skipped on Linux and macOS.
# -----------------------------------------------------------------------------
BeforeAll { . ([IO.Path]::Combine($PSScriptRoot, 'TestHelpers.ps1')) }
AfterAll { Remove-TkTestWork }

Describe 'Batch wrappers' {
    It 'prints help for /? and for --help' -Skip:($env:OS -ne 'Windows_NT') {
        $a = Invoke-TkTest 'get-pods' @('/?') -Batch -NoMocks
        $b = Invoke-TkTest 'get-pods' @('--help') -Batch -NoMocks
        $a.Code | Should -Be 0
        $a.Text | Should -Match 'PURPOSE'
        $a.Text | Should -Be $b.Text
    }
    It 'passes the exit code of the script through' -Skip:($env:OS -ne 'Windows_NT') {
        (Invoke-TkTest 'get-pods' @('--bogus') -Batch).Code | Should -Be 2
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Batch -Mode 'refused').Code | Should -Be 4
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Batch -Mode 'forbidden').Code | Should -Be 5
        (Invoke-TkTest 'delete-namespace' @('--namespace', 'kube-system', '--yes') -Batch).Code | Should -Be 16
    }
    It 'passes an argument with a space through as one argument' -Skip:($env:OS -ne 'Windows_NT') {
        $r = Invoke-TkTest 'create-configmap' @('--namespace', 'demo', '--name', 'greeting', '--data', 'greeting=hello world') -Batch
        $r.Code | Should -Be 0
        $r.Calls | Should -Match "`t--from-literal=greeting=hello world`t"
    }
    It 'runs from another working folder and from a path with spaces' -Skip:($env:OS -ne 'Windows_NT') {
        $dir = [IO.Path]::Combine($global:TkTest.Work, 'dir with space')
        [void][IO.Directory]::CreateDirectory($dir)
        $link = [IO.Path]::Combine($dir, 'tool kit')
        [void](New-Item -ItemType Junction -Path $link -Target $global:TkTest.Root)
        Push-Location -LiteralPath $env:SystemRoot
        try {
            $file = [IO.Path]::Combine($dir, 'my report.csv')
            $r = Invoke-TkTest '' @('--output', 'csv', '--output-file', $file) -Batch -ScriptPath ([IO.Path]::Combine($link, 'scripts', '47-airgap', 'get-version-matrix.bat'))
            $r.Code | Should -Be 0
            (Test-Path -LiteralPath $file) | Should -BeTrue
        } finally {
            Pop-Location
            if (Test-Path -LiteralPath $link) { [IO.Directory]::Delete($link) }
        }
    }
    It 'uses the same option names as the Bash version' -Skip:($env:OS -ne 'Windows_NT') {
        $r = Invoke-TkTest 'get-pods' @('--namespace', 'demo', '--output', 'json') -Batch
        $r.Code | Should -Be 0
        ($r.Text | ConvertFrom-Json).script | Should -Be 'get-pods'
    }
}
