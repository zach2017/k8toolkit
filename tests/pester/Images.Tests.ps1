# -----------------------------------------------------------------------------
# Images.Tests.ps1 - the global image list and the image upgrade scripts
# (scripts\49-image-upgrades), tested with stand-ins for kubectl and helm. No
# cluster is touched. The image list that the tests change is a copy in a
# temporary folder. The same cases as tests/bats/images.bats.
#
# Run: scripts\42-testing\run-unit-tests.bat   (or: pwsh tests/pester/run.ps1 pester)
# -----------------------------------------------------------------------------
BeforeAll {
    . ([IO.Path]::Combine($PSScriptRoot, 'TestHelpers.ps1'))
    $global:TkImg = @{
        Source = [IO.Path]::Combine($global:TkTest.Root, 'config', 'images.yaml')
        List   = [IO.Path]::Combine($global:TkTest.Work, 'images.yaml')
        Tab    = "`t"
    }
    # A fresh copy of the image list for a test.
    function global:Reset-TkImgList { Copy-Item -LiteralPath $global:TkImg.Source -Destination $global:TkImg.List -Force }
    function global:Get-TkImgText([string]$Path) { return [IO.File]::ReadAllText($Path) }
    # Run a script while the stand-in tools print the given text for every server call.
    function global:Invoke-TkImgTest([string]$Name, [string[]]$Arguments, [string]$Stdout = '', [string]$Mode = '') {
        $before = $env:TK_MOCK_STDOUT
        try {
            $env:TK_MOCK_STDOUT = $Stdout
            return (Invoke-TkTest $Name $Arguments -Mode $Mode)
        } finally { [Environment]::SetEnvironmentVariable('TK_MOCK_STDOUT', $before) }
    }
    # Run a script while single calls get their own answers (TK_MOCK_RULES of the stand-in tools).
    function global:Invoke-TkImgRules([string]$Name, [string[]]$Arguments, [string[]]$Rules) {
        $file = [IO.Path]::Combine($global:TkTest.Work, 'rules.txt')
        [IO.File]::WriteAllLines($file, $Rules, (New-Object System.Text.UTF8Encoding($false)))
        $before = $env:TK_MOCK_RULES
        try {
            $env:TK_MOCK_RULES = $file
            return (Invoke-TkTest $Name $Arguments)
        } finally { [Environment]::SetEnvironmentVariable('TK_MOCK_RULES', $before) }
    }
    # Answers for the Ready pods of the main lane and of the new lane (two wanted each), and for
    # one gateway route that sends NewShare percent of the requests to the new lane.
    function global:Get-TkImgLaneRules([int]$MainReady, [int]$NewReady, [int]$NewShare) {
        $row = { param($h, $w) (@('demo', 'java-api-server', '0', 'g:istio-ingress/demo-gateway,', 'h:api.demo.local,', $h, 'p:8080', "w:$w", 'destination,weight,', 'host,port,', 'o:<no value>') -join '\t') }
        return @(
            ("get deployment java-api-server-candidate `t2" + '\t' + $NewReady),
            ("get deployment java-api-server `t2" + '\t' + $MainReady),
            ("get virtualservices.networking.istio.io`t" + (& $row 'java-api-server' (100 - $NewShare)) + '\n' + (& $row 'java-api-server-candidate' $NewShare))
        )
    }
    # One route row as the route listing prints it: a plain gateway route to java-api-server.
    $global:TkImg.RouteRow = @('demo', 'java-api-server', '0', 'g:istio-ingress/demo-gateway,', 'h:api.demo.local,', 'java-api-server', 'p:8080', 'w:<no value>', 'destination,', 'host,port,', 'o:<no value>') -join "`t"
}
AfterAll { Remove-TkTestWork }

Describe 'The image list' {
    It 'shows services and pinned platform images without calling any tool' {
        Reset-TkImgList
        $r = Invoke-TkTest 'list-images' @('--image-list', $global:TkImg.List) -NoMocks
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'java-api-server\s+application\s.*upgrade-image'
        $r.Text | Should -Match 'keycloak\s+platform\s.*upgrade-keycloak'
        $r.Text | Should -Match 'istiod\s+chart\s.*upgrade-istiod'
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'leaves out platform images and charts with --kind application' {
        Reset-TkImgList
        $r = Invoke-TkTest 'list-images' @('--kind', 'application', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'java-home'
        $r.Text | Should -Not -Match 'keycloak'
        $r.Text | Should -Not -Match 'chart'
    }
    It 'gives exit code 14 when the image list is missing' {
        $before = $env:IMAGE_LIST_FILE
        try {
            $env:IMAGE_LIST_FILE = [IO.Path]::Combine($global:TkTest.Work, 'nope.yaml')
            (Invoke-TkTest 'list-images' @()).Code | Should -Be 14
        } finally { [Environment]::SetEnvironmentVariable('IMAGE_LIST_FILE', $before) }
    }
    It 'writes the new version, keeps the old one as previous and touches nothing else' {
        Reset-TkImgList
        $r = Invoke-TkTest 'set-image-version' @('--name', 'java-api-server', '--tag', '1.0.1', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 0
        $old = @([IO.File]::ReadAllLines($global:TkImg.Source)); $new = @([IO.File]::ReadAllLines($global:TkImg.List))
        $new.Count | Should -Be $old.Count
        $changed = @(0..($old.Count - 1) | Where-Object { $old[$_] -cne $new[$_] })
        $changed.Count | Should -Be 2
        ($changed | ForEach-Object { $new[$_] }) -join '|' | Should -Be '  current: "1.0.1"|  previous: "1.0.0"'
    }
    It 'writes nothing with --dry-run' {
        Reset-TkImgList
        $r = Invoke-TkTest 'set-image-version' @('--name', 'java-api-server', '--tag', '1.0.1', '--image-list', $global:TkImg.List, '--dry-run')
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'PREVIEW ONLY'
        (Get-TkImgText $global:TkImg.List) | Should -Be (Get-TkImgText $global:TkImg.Source)
    }
    It 'refuses the tag latest (2) and an unknown service (6)' {
        Reset-TkImgList
        (Invoke-TkTest 'set-image-version' @('--name', 'java-api-server', '--tag', 'latest', '--image-list', $global:TkImg.List)).Code | Should -Be 2
        (Invoke-TkTest 'set-image-version' @('--name', 'no-such-service', '--tag', '1.0.1', '--image-list', $global:TkImg.List)).Code | Should -Be 6
        (Get-TkImgText $global:TkImg.List) | Should -Be (Get-TkImgText $global:TkImg.Source)
    }
    It 'stops an upgrade with exit code 14 at a broken entry, before the cluster is asked' {
        Reset-TkImgList
        [IO.File]::WriteAllText($global:TkImg.List, (Get-TkImgText $global:TkImg.List).Replace('steps: "10,50,100"', 'steps: "10;rm -rf x"'))
        $r = Invoke-TkTest 'upgrade-image' @('--name', 'java-api-server', '--tag', '1.0.1', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 14
        $r.Text | Should -Match 'steps'
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'ends compare-images with exit code 20 when a service runs another version than the list says' {
        Reset-TkImgList
        $r = Invoke-TkImgTest 'compare-images' @('--image-list', $global:TkImg.List) (@('demo', 'java-api-server', 'java-api-server:0.9.0') -join "`t")
        $r.Code | Should -Be 20
        $r.Text | Should -Match 'java-api-server:0\.9\.0\s+DIFFERENT'
        $r.Text | Should -Match 'java-home.*NOT DEPLOYED'
    }
    It 'treats a copy of the image in another registry as the same image' {
        Reset-TkImgList
        $r = Invoke-TkImgTest 'compare-images' @('--image-list', $global:TkImg.List, '--namespace', 'demo') (@('demo', 'java-api-server', 'registry.example.com:5000/java-api-server:1.0.0') -join "`t")
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'registry\.example\.com:5000/java-api-server:1\.0\.0\s+SAME'
    }
}

Describe 'Moving requests' {
    It 'refuses a share above 100 with exit code 2 and changes nothing' {
        Reset-TkImgList
        $r = Invoke-TkTest 'set-image-traffic' @('--name', 'java-api-server', '--percent', '150', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 2
        $r.Calls | Should -Not -Match "`tpatch`t"
    }
    It 'patches the route with both lanes and their weights' {
        Reset-TkImgList
        $r = Invoke-TkImgTest 'set-image-traffic' @('--name', 'java-api-server', '--percent', '25', '--image-list', $global:TkImg.List) $global:TkImg.RouteRow
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'main lane 75%, new lane 25%'
        $r.Calls | Should -Match "patch`tvirtualservices\.networking\.istio\.io`tjava-api-server`t--namespace=demo`t--type=json`t--patch-file="
    }
    It 'sends every route change as a server-side dry run with --dry-run' {
        Reset-TkImgList
        $r = Invoke-TkImgTest 'set-image-traffic' @('--name', 'java-api-server', '--percent', '25', '--image-list', $global:TkImg.List, '--dry-run') $global:TkImg.RouteRow
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'DRY RUN'
        $patches = @($r.Calls -split "`n" | Where-Object { $_ -match "`t(patch|apply)`t" })
        ($patches.Count -ge 1) | Should -BeTrue
        @($patches | Where-Object { $_ -notmatch '--dry-run=server' }).Count | Should -Be 0
    }
    It 'gives exit code 5 without permission and says that no route was changed' {
        Reset-TkImgList
        $r = Invoke-TkImgTest 'set-image-traffic' @('--name', 'java-api-server', '--percent', '25', '--image-list', $global:TkImg.List) '' 'forbidden'
        $r.Code | Should -Be 5
        $r.Text | Should -Match 'No route was changed\.'
        $r.Calls | Should -Not -Match "`tpatch`t"
    }
    It 'does not send requests back to a main lane without a Ready pod (15) and changes no route' {
        Reset-TkImgList
        $rules = Get-TkImgLaneRules 0 2 100
        $r = Invoke-TkImgRules 'set-image-traffic' @('--name', 'java-api-server', '--percent', '0', '--image-list', $global:TkImg.List) $rules
        $r.Code | Should -Be 15
        $r.Text | Should -Match 'The main lane of java-api-server has no Ready pod \(0 Ready, 2 wanted\)'
        $r.Text | Should -Match 'no route was changed'
        $r.Calls | Should -Not -Match "`t(patch|delete|apply)`t"
        $r = Invoke-TkImgRules 'rollback-image-upgrade' @('--name', 'java-api-server', '--image-list', $global:TkImg.List, '--drain-seconds', '0') $rules
        $r.Code | Should -Be 15
        $r.Calls | Should -Not -Match "`t(patch|uninstall)`t"
    }
    It 'allows more requests for the new lane while the main lane has no Ready pod' {
        Reset-TkImgList
        $r = Invoke-TkImgRules 'set-image-traffic' @('--name', 'java-api-server', '--percent', '100', '--image-list', $global:TkImg.List) (Get-TkImgLaneRules 0 2 50)
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'main lane 0%, new lane 100%'
        $r.Calls | Should -Match "`tpatch`t"
    }
    It 'sends the requests back to a main lane without a Ready pod with --force and says what that means' {
        Reset-TkImgList
        $r = Invoke-TkImgRules 'set-image-traffic' @('--name', 'java-api-server', '--percent', '0', '--image-list', $global:TkImg.List, '--force') (Get-TkImgLaneRules 0 2 100)
        $r.Code | Should -Be 0
        $r.Text | Should -Match '--force: the requests are sent there anyway'
        $r.Text | Should -Match 'main lane 100%, new lane 0%'
        $r.Calls | Should -Match "`tpatch`t"
    }
    It 'warns when the main lane has fewer Ready pods than the new lane, and goes on' {
        Reset-TkImgList
        $r = Invoke-TkImgRules 'set-image-traffic' @('--name', 'java-api-server', '--percent', '0', '--image-list', $global:TkImg.List) (Get-TkImgLaneRules 1 2 100)
        $r.Code | Should -Be 0
        $r.Text | Should -Match 'The main lane of java-api-server has 1 Ready pod\(s\); the new lane ran with 2\.'
        $r.Calls | Should -Match "`tpatch`t"
    }
    It 'names an autoscaler of the main lane in check-image-upgrade-prerequisites' {
        Reset-TkImgList
        $rules = @("get horizontalpodautoscalers.autoscaling`t" + 'keda-hpa-java-api-server\tDeployment\tjava-api-server\t1\t5\nother\tDeployment\tjava-admin\t2\t4')
        $r = Invoke-TkImgRules 'check-image-upgrade-prerequisites' @('--name', 'java-api-server', '--image-list', $global:TkImg.List, '--skip-http-tests') $rules
        $r.Text | Should -Match '\[WARN\] No autoscaler changes the size of java-api-server during the upgrade'
        $r.Text | Should -Match 'HorizontalPodAutoscaler keda-hpa-java-api-server keeps java-api-server between 1 and 5 pod\(s\)'
        $r.Text | Should -Not -Match 'java-admin between'
        $r.Text | Should -Match 'pause-scaled-object'
    }
    It 'refuses steps that are not numbers from 1 to 100' {
        Reset-TkImgList
        (Invoke-TkTest 'shift-image-traffic' @('--name', 'java-api-server', '--steps', '10,500', '--image-list', $global:TkImg.List)).Code | Should -Be 2
        (Invoke-TkTest 'shift-image-traffic' @('--name', 'java-api-server', '--steps', 'ten', '--image-list', $global:TkImg.List)).Code | Should -Be 2
    }
}

Describe 'The upgrade' {
    It 'refuses the tag latest with exit code 2' {
        Reset-TkImgList
        $r = Invoke-TkTest 'start-image-upgrade' @('--name', 'java-api-server', '--tag', 'latest', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 2
        $r.Calls | Should -BeNullOrEmpty
    }
    It 'sends a service with strategy rolling to upgrade-image (16)' {
        Reset-TkImgList
        $r = Invoke-TkTest 'start-image-upgrade' @('--name', 'java-mtls-server', '--tag', '1.0.1', '--image-list', $global:TkImg.List)
        $r.Code | Should -Be 16
        $r.Text | Should -Match 'upgrade-image'
    }
    It 'names a cluster that cannot be reached (4) instead of calling the service not deployed' {
        Reset-TkImgList
        $r = Invoke-TkTest 'upgrade-image' @('--name', 'java-api-server', '--tag', '1.0.1', '--image-list', $global:TkImg.List) -Mode 'refused'
        $r.Code | Should -Be 4
        $r.Text | Should -Not -Match 'is not deployed'
    }
    It 'accepts only services that are in the image list (6)' {
        Reset-TkImgList
        foreach ($s in 'upgrade-image', 'rollback-image-upgrade', 'promote-image-upgrade', 'get-image-upgrade-status', 'test-image-candidate') {
            (Invoke-TkTest $s @('--name', 'no-such-service', '--image-list', $global:TkImg.List)).Code | Should -Be 6
        }
    }
}
