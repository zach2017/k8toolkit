# =============================================================================
# create-network-policy.ps1 - Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...).
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : CHANGE (modifies resources)
# Help      : .\create-network-policy.ps1 --help   (or create-network-policy.bat /?)
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-network-policy  (version 1.0.0, category 11-networking)

PURPOSE
  Create or update a NetworkPolicy from a well-known pattern (default deny,
  allow from a namespace, allow DNS ...).

SIMPLE EXPLANATION
  A NetworkPolicy is a rule about which doors inside the store may be used.
  'Default deny' locks every internal door; 'allow' policies then hand out
  keys to exactly the staff who need them. This script writes the most
  common rules for you.

WHEN TO USE
  - You need a new network policy.

USAGE
  Linux/macOS   ./create-network-policy.sh --name VALUE --type VALUE [OPTIONS]
  Windows       create-network-policy.bat --name VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-network-policy.ps1 --name VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Policy name
  --type VALUE          Policy pattern

OPTIONAL ARGUMENTS
  --pod-selector VALUE  Labels of the pods the policy applies to, KEY=VALUE
                        (default: every pod in the namespace) (repeatable)
  --from-namespace VALUE
                        Namespace that may connect (allow-from-namespace)
  --from-pod-selector VALUE
                        Labels of the pods that may connect, KEY=VALUE
                        (allow-from-pods, allow-from-namespace) (repeatable)
  --to-namespace VALUE  Namespace the pods may connect to
                        (allow-egress-to-namespace)
  --port VALUE          TCP port to allow (repeatable; default: all ports)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --help, -h, /?        Show this help and exit
  --version             Show the script version and exit
  --examples            Show usage examples and exit
  --explain             Explain what the script does and exit
  --profile VALUE       Configuration profile (kind, aks, generic, ...)
  --verbose             Show additional details
  --debug               Show diagnostic information (commands that run)
  --no-color            Disable terminal colors
  --non-interactive     Never prompt; fail instead of asking

EXAMPLES
  Linux/macOS
    ./create-network-policy.sh --namespace demo --name default-deny --type default-deny-ingress --dry-run
    ./create-network-policy.sh --namespace demo --name allow-gateway --type allow-from-namespace --from-namespace istio-ingress --pod-selector app=grocery-api --port 8080
    ./create-network-policy.sh --namespace demo --name allow-dns --type allow-dns-egress
  Windows
    create-network-policy.bat --namespace demo --name default-deny --type default-deny-ingress --dry-run
    create-network-policy.bat --namespace demo --name allow-gateway --type allow-from-namespace --from-namespace istio-ingress --pod-selector app=grocery-api --port 8080
    create-network-policy.bat --namespace demo --name allow-dns --type allow-dns-egress

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: NetworkPolicy>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Policies add up: traffic is allowed when any policy allows it. A pod
  selected by no policy accepts everything.
  With Istio sidecars, allow traffic from the gateway namespace to the
  application port. Ports 15008 (HBONE) and 15090 (Prometheus scrape of the
  sidecar) may be needed depending on the mesh mode.
  The network plugin must enforce NetworkPolicies, otherwise the object is
  stored but has no effect.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch networkpolicy

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-network-policies, check-network-policy, apply-network-policy,
  delete-network-policy

EXIT CODES
  0   Success
  1   General error
  2   Invalid arguments
  3   Missing prerequisite
  4   Cluster unavailable
  5   Permission denied
  6   Resource missing
  7   Timeout
  8   Validation failure
  9   Deployment failure
  10  Authentication failure
  11  Network failure
  12  TLS or certificate failure
  13  Helm failure
  14  Configuration failure
  15  Health check failure
  16  Unsupported operation
  17  Resource conflict
  18  User cancellation
  19  Partial success
  20  Warning promoted to failure
  130 Interrupted with Ctrl+C

DOCUMENTATION
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
'@
Initialize-Tk @{ Name = 'create-network-policy'; Purpose = 'Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Policy name'
Add-TkArg 'type' 'value' '' 'enum:default-deny-ingress,default-deny-egress,default-deny-all,allow-same-namespace,allow-from-namespace,allow-from-pods,allow-dns-egress,allow-egress-to-namespace' 1 'Policy pattern'
Add-TkArg 'pod-selector' 'multi' '' 'kv' 0 'Labels of the pods the policy applies to, KEY=VALUE (default: every pod in the namespace)'
Add-TkArg 'from-namespace' 'value' '' 'label' 0 'Namespace that may connect (allow-from-namespace)'
Add-TkArg 'from-pod-selector' 'multi' '' 'kv' 0 'Labels of the pods that may connect, KEY=VALUE (allow-from-pods, allow-from-namespace)'
Add-TkArg 'to-namespace' 'value' '' 'label' 0 'Namespace the pods may connect to (allow-egress-to-namespace)'
Add-TkArg 'port' 'multi' '' 'port' 0 'TCP port to allow (repeatable; default: all ports)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_netpol_manifest = (@'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  podSelector: {}                                   #?!pod-selector
  podSelector:                                      #?pod-selector
    matchLabels:                                    #?pod-selector
      %{k}: %{v|q}                                  #*pod-selector
  policyTypes:
    - Ingress                                       #?p-ingress
    - Egress                                        #?p-egress
  ingress:                                          #?r-ingress
    - from:                                         #?r-ingress
        - podSelector: {}                           #?r-same-ns
        - namespaceSelector:                        #?r-ingress,from-namespace
            matchLabels:                            #?r-ingress,from-namespace
              kubernetes.io/metadata.name: %{from-namespace}    #?r-ingress,from-namespace
          podSelector:                              #?r-ingress,from-namespace,from-pod-selector
            matchLabels:                            #?r-ingress,from-namespace,from-pod-selector
        - podSelector:                              #?r-ingress,!from-namespace,from-pod-selector
            matchLabels:                            #?r-ingress,!from-namespace,from-pod-selector
              %{k}: %{v|q}                          #*from-pod-selector   #?r-ingress
      ports:                                        #?r-ingress,port
        - {protocol: TCP, port: %{item|int}}        #*port   #?r-ingress
  egress:                                           #?r-egress
    - to:                                           #?r-dns
        - namespaceSelector:                        #?r-dns
            matchLabels:                            #?r-dns
              kubernetes.io/metadata.name: kube-system   #?r-dns
      ports:                                        #?r-dns
        - {protocol: UDP, port: 53}                 #?r-dns
        - {protocol: TCP, port: 53}                 #?r-dns
    - to:                                           #?r-to-ns
        - namespaceSelector:                        #?r-to-ns
            matchLabels:                            #?r-to-ns
              kubernetes.io/metadata.name: %{to-namespace}   #?r-to-ns
      ports:                                        #?r-to-ns,port
        - {protocol: TCP, port: %{item|int}}        #*port   #?r-to-ns
'@) -replace "`r", ''

function Invoke-Main {
    if ("$($Opt['type'])" -ceq 'default-deny-ingress') {
        $Opt['p-ingress'] = 'true'
    } elseif ("$($Opt['type'])" -ceq 'default-deny-egress') {
        $Opt['p-egress'] = 'true'
        Invoke-TkWarn @('Denying all egress also blocks DNS. Add a second policy with --type allow-dns-egress, or names will stop resolving.')
    } elseif ("$($Opt['type'])" -ceq 'default-deny-all') {
        $Opt['p-ingress'] = 'true'
        $Opt['p-egress'] = 'true'
        Invoke-TkWarn @('Denying all egress also blocks DNS. Add a second policy with --type allow-dns-egress, or names will stop resolving.')
    } elseif ("$($Opt['type'])" -ceq 'allow-same-namespace') {
        $Opt['p-ingress'] = 'true'
        $Opt['r-ingress'] = 'true'
        $Opt['r-same-ns'] = 'true'
    } elseif ("$($Opt['type'])" -ceq 'allow-from-namespace') {
        Invoke-TkRequire @('from-namespace')
        $Opt['p-ingress'] = 'true'
        $Opt['r-ingress'] = 'true'
    } elseif ("$($Opt['type'])" -ceq 'allow-from-pods') {
        Invoke-TkRequire @('from-pod-selector')
        $Opt['p-ingress'] = 'true'
        $Opt['r-ingress'] = 'true'
    } elseif ("$($Opt['type'])" -ceq 'allow-dns-egress') {
        $Opt['p-egress'] = 'true'
        $Opt['r-egress'] = 'true'
        $Opt['r-dns'] = 'true'
    } elseif ("$($Opt['type'])" -ceq 'allow-egress-to-namespace') {
        Invoke-TkRequire @('to-namespace')
        $Opt['p-egress'] = 'true'
        $Opt['r-egress'] = 'true'
        $Opt['r-to-ns'] = 'true'
    }
    Invoke-TkNote @('Tip: use --dry-run first, and apply deny policies in stages (allow rules first, deny last) to avoid locking the application out.')
    Invoke-TkApply @($Tpl_netpol_manifest)
}

Start-Tk { Invoke-Main }
