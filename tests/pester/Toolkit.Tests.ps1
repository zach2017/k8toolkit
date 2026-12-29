# -----------------------------------------------------------------------------
# Toolkit.Tests.ps1 - behaviour of the PowerShell scripts, tested with stand-ins
# for kubectl, helm, docker and az. No cluster, registry or cloud account is
# touched; nothing is installed. The same cases as tests/bats/toolkit.bats.
#
# Run: scripts\42-testing\run-unit-tests.bat   (or: pwsh tests/pester/run.ps1 pester)
# -----------------------------------------------------------------------------
BeforeAll { . ([IO.Path]::Combine($PSScriptRoot, 'TestHelpers.ps1')) }
AfterAll { Remove-TkTestWork }

Describe 'Help' {
    It 'works without tools, cluster or kubeconfig' {
        $r = Invoke-TkTest 'get-pods' @('--help') -NoMocks
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'PURPOSE'
        $r.Text | Should -Match 'EXIT CODES'
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'prints the same help for -h and /? as for --help' {
        $expected = (Invoke-TkTest 'get-pods' @('--help') -NoMocks).Text
        (Invoke-TkTest 'get-pods' @('-h') -NoMocks).Text | Should -Be $expected
        (Invoke-TkTest 'get-pods' @('/?') -NoMocks).Text | Should -Be $expected
    }
    It 'prints the script name and version for --version' {
        $r = Invoke-TkTest 'get-pods' @('--version')
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'get-pods'
        $r.Text | Should -Match '1\.0\.0'
    }
}

Describe 'Arguments' {
    It 'stops with exit code 2 at an unknown option, before any tool is called' {
        $r = Invoke-TkTest 'get-pods' @('--bogus')
        $r.Code | Should -Be 2
        $r.Text | Should -Match '--bogus'
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'gives exit code 2 when a required argument is missing' {
        (Invoke-TkTest 'delete-pod' @()).Code | Should -Be 2
    }
    It 'rejects an invalid namespace name and never sends it to kubectl' {
        $r = Invoke-TkTest 'get-pods' @('--namespace', 'Bad_Name')
        $r.Code | Should -Be 2
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'gives exit code 2 for an invalid timeout and an unknown output format' {
        (Invoke-TkTest 'get-pods' @('--timeout', 'abc')).Code | Should -Be 2
        (Invoke-TkTest 'get-pods' @('--output', 'xml')).Code | Should -Be 2
    }
    It 'gives exit code 14 for an unknown profile' {
        (Invoke-TkTest 'get-pods' @('--profile', 'no-such-profile')).Code | Should -Be 14
    }
    It 'gives exit code 6 for a script that is not in the catalog' {
        (Invoke-TkTest 'get-script-help' @('--name', 'no-such-script')).Code | Should -Be 6
    }
}

Describe 'Tools and the cluster' {
    It 'gives exit code 3 and names the tool when a tool is missing' -Skip:((Test-Path '/usr/bin/kubectl') -or (Test-Path '/bin/kubectl') -or [bool]($env:OS -eq 'Windows_NT' -and (Test-Path ([IO.Path]::Combine($env:SystemRoot, 'System32', 'kubectl.exe'))))) {
        $r = Invoke-TkTest 'get-pods' @('--namespace', 'demo') -NoMocks
        $r.Code | Should -Be 3
        $r.Text | Should -Match 'kubectl'
    }
    It 'gives exit code 4 when the cluster cannot be reached' {
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Mode 'refused').Code | Should -Be 4
    }
    It 'gives exit code 5 when permission is missing' {
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Mode 'forbidden').Code | Should -Be 5
    }
    It 'gives exit code 6 when the object does not exist' {
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Mode 'notfound').Code | Should -Be 6
    }
    It 'gives exit code 7 at a timeout' {
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Mode 'timeout').Code | Should -Be 7
    }
    It 'gives exit code 10 when the sign-in is not valid' {
        (Invoke-TkTest 'get-pods' @('--namespace', 'demo') -Mode 'unauthorized').Code | Should -Be 10
    }
    It 'passes namespace and context to kubectl exactly as given' {
        $r = Invoke-TkTest 'get-pods' @('--namespace', 'demo', '--context', 'other-cluster')
        $r.Code | Should -Be 0
        $r.Calls | Should -Match '--context=other-cluster'
        $r.Calls | Should -Match '--namespace=demo'
    }
    It 'passes a value with a space to kubectl as one argument' {
        $r = Invoke-TkTest 'create-configmap' @('--namespace', 'demo', '--name', 'greeting', '--data', 'greeting=hello world')
        $r.Code | Should -Be 0
        $r.Calls | Should -Match "`t--from-literal=greeting=hello world`t"
    }
    It 'prints valid JSON for --output json' {
        $r = Invoke-TkTest 'get-pods' @('--namespace', 'demo', '--output', 'json')
        $r.Code | Should -Be 0
        ($r.Text | ConvertFrom-Json).script | Should -Be 'get-pods'
    }
}

Describe 'Safety' {
    It 'sends every change to the API server as a dry run only with --dry-run' {
        $r = Invoke-TkTest 'create-namespace' @('--namespace', 'demo', '--dry-run')
        $r.Code | Should -Be 0
        $applies = @($r.Calls -split "`n" | Where-Object { $_ -match "`tapply`t" })
        $applies.Count -gt 0 | Should -BeTrue
        @($applies | Where-Object { $_ -notmatch '--dry-run=server' }).Count | Should -Be 0
    }
    It 'only previews an operation that has no real dry run' {
        $r = Invoke-TkTest 'restart-deployment' @('--namespace', 'demo', '--name', 'web', '--dry-run')
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'PREVIEW ONLY'
        $r.Calls | Should -Not -Match "`trollout`t"
    }
    It 'refuses a deletion without --yes and deletes nothing' {
        $r = Invoke-TkTest 'delete-namespace' @('--namespace', 'demo')
        $r.Code | Should -Be 2
        $r.Text | Should -Match '--yes'
        $r.Calls | Should -Not -Match "`tdelete`t"
    }
    It 'never deletes a protected system namespace, even with --yes' {
        $r = Invoke-TkTest 'delete-namespace' @('--namespace', 'kube-system', '--yes')
        $r.Code | Should -Be 16
        $r.Calls | Should -Not -Match "`tdelete`t"
    }
}

Describe 'helm, docker and az' {
    It 'lists Helm releases in the requested namespace' {
        $r = Invoke-TkTest 'list-helm-releases' @('--namespace', 'demo')
        $r.Code | Should -Be 0
        $r.Calls | Should -Match "helm`tlist`t--namespace=demo"
    }
    It 'needs --yes to uninstall, and removes nothing with --dry-run' {
        $r = Invoke-TkTest 'uninstall-helm-release' @('--namespace', 'demo', '--release', 'web')
        $r.Code | Should -Be 2
        $r.Calls | Should -Not -Match "helm`tuninstall"
        $r = Invoke-TkTest 'uninstall-helm-release' @('--namespace', 'demo', '--release', 'web', '--dry-run', '--yes')
        $r.Code | Should -Be 0
        @($r.Calls -split "`n" | Where-Object { $_ -match "helm`tuninstall" -and $_ -notmatch '--dry-run' }).Count | Should -Be 0
    }
    It 'lists Docker images without changing anything' {
        $r = Invoke-TkTest 'get-docker-images' @()
        $r.Code | Should -Be 0
        $r.Calls | Should -Match "docker`timages"
        $r.Calls | Should -Not -Match "docker`t(rmi|push|pull|build)"
    }
    It 'lists AKS clusters with a read-only call' {
        $r = Invoke-TkTest 'list-aks-clusters' @()
        $r.Code | Should -Be 0
        $r.Calls | Should -Match "az`taks`tlist"
        $r.Calls | Should -Not -Match "az`t(login|aks`tcreate|aks`tdelete|group`tcreate|role)"
    }
}

Describe 'Paths and files' {
    It 'runs from a path with spaces and writes to a path with spaces' {
        $dir = [IO.Path]::Combine($global:TkTest.Work, 'dir with space')
        [void][IO.Directory]::CreateDirectory($dir)
        $link = [IO.Path]::Combine($dir, 'tool kit')
        if ($global:TkTest.OnWindows) { [void](New-Item -ItemType Junction -Path $link -Target $global:TkTest.Root) } else { [void](New-Item -ItemType SymbolicLink -Path $link -Target $global:TkTest.Root) }
        try {
            $file = [IO.Path]::Combine($dir, 'my report.csv')
            $script = [IO.Path]::Combine($link, 'scripts', '47-airgap', 'get-version-matrix.ps1')
            $r = Invoke-TkTest '' @('--output', 'csv', '--output-file', $file) -ScriptPath $script
            $r.Code | Should -Be 0
            (Test-Path -LiteralPath $file) | Should -BeTrue
            ([IO.File]::ReadAllText($file)) | Should -Match 'keycloak'
        } finally {
            # Remove the link itself, never what it points to.
            if (Test-Path -LiteralPath $link) { [IO.Directory]::Delete($link) }
        }
    }
    It 'finds scripts by words in the catalog' {
        $r = Invoke-TkTest 'search-scripts' @('--text', 'client secret', '--output', 'csv')
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'create-keycloak-client-secret'
    }
}

Describe 'Air gap' {
    It 'loads image archives only when they match their checksums' {
        $dir = [IO.Path]::Combine($global:TkTest.Work, 'images')
        [void][IO.Directory]::CreateDirectory($dir)
        $tar = [IO.Path]::Combine($dir, 'app_1.0.0.tar')
        [IO.File]::WriteAllText($tar, "image data`n")
        $sum = (Get-FileHash -LiteralPath $tar -Algorithm SHA256).Hash.ToLowerInvariant()
        [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'SHA256SUMS'), "$sum  app_1.0.0.tar`n")
        $r = Invoke-TkTest 'import-image-archives' @('--input-dir', $dir, '--dry-run')
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'Checksums verified'
        [IO.File]::AppendAllText($tar, "changed on the way`n")
        $r = Invoke-TkTest 'import-image-archives' @('--input-dir', $dir, '--dry-run')
        $r.Code | Should -Be 8
        $r.Text | Should -Match 'CHANGED  app_1\.0\.0\.tar'
        $r.Calls | Should -Not -Match "docker`tload"
    }
}
