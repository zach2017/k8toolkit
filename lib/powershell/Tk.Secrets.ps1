# =============================================================================
# Tk.Secrets.ps1 - handling secret values without leaking them.
#
# Mirrors lib/bash/tk-secrets.sh. A secret value never appears on a command
# line, in a log line or on standard output. Values come from a protected
# file, an environment variable or a hidden prompt, and anything written to
# disk goes to a temporary file in the per-user temp folder that is removed
# when the script ends.
# Reminder: a Kubernetes Secret is base64 ENCODED, not encrypted.
# =============================================================================

function Get-TkSecretFromFile([string]$File) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { Stop-Tk $global:TkE.Args "Cannot read the secret file: $File" }
    $text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).ProviderPath)
    return $text.TrimEnd("`r", "`n")
}

# Get-TkSecretValue FILE PROMPT : the secret from FILE, or from a hidden prompt.
function Get-TkSecretValue([string]$File, [string]$Prompt) {
    if ($File) { return (Get-TkSecretFromFile $File) }
    if (-not (Test-TkInteractive)) {
        Stop-Tk $global:TkE.Args 'No secret value was given. Use a protected file (for example --password-file FILE), or run the script interactively to be prompted.'
    }
    $sec = Read-Host -Prompt "$Prompt (input is hidden)" -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try { $v = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
    if (-not $v) { Stop-Tk $global:TkE.Args 'An empty value was entered. Nothing was changed.' }
    return $v
}

# Get-TkRandomString LENGTH : letters and digits from the system random source.
function Get-TkRandomString([int]$Length = 32) {
    $chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $sb = New-Object System.Text.StringBuilder
    $buf = New-Object byte[] 1
    try {
        while ($sb.Length -lt $Length) {
            $rng.GetBytes($buf)
            # Reject values that would make some characters more likely than others.
            if ($buf[0] -lt 248) { [void]$sb.Append($chars[$buf[0] % 62]) }
        }
    } finally { $rng.Dispose() }
    return $sb.ToString()
}

function ConvertTo-TkBase64([string]$Text) { return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text)) }

# secret-env-file OUT : see tk_secret_env_file in the Bash library.
function Invoke-TkSecretEnvFile([string[]]$A) {
    $out = $A[0]
    $lines = New-Object System.Collections.ArrayList
    $envFile = [string]$global:TkOpt['env-file']
    if ($envFile) {
        if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) { Stop-Tk $global:TkE.Args "Cannot read the env file: $envFile" }
        foreach ($l in [IO.File]::ReadAllLines((Resolve-Path -LiteralPath $envFile).ProviderPath)) {
            if ($l -match '^\s*#') { continue }
            if ($l.Contains('=')) { [void]$lines.Add($l) }
        }
    }
    foreach ($item in (Get-TkItems $global:TkOpt['variable'])) {
        $eq = $item.IndexOf('=')
        $key = $item; $var = ''
        if ($eq -ge 0) { $key = $item.Substring(0, $eq); $var = $item.Substring($eq + 1) }
        if ($var -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { Stop-Tk $global:TkE.Args "Invalid environment variable name in --variable ${key}=...: use letters, digits and underscores." }
        $val = [Environment]::GetEnvironmentVariable($var)
        if ($null -eq $val) { Stop-Tk $global:TkE.Args "Environment variable $var is not set (needed for key $key)." }
        if ($val.Contains("`n")) { Stop-Tk $global:TkE.Args "The value of $var has several lines; use create-secret-from-file for multi-line values." }
        [void]$lines.Add("$key=$val")
    }
    if ($lines.Count -eq 0) { Stop-Tk $global:TkE.Args 'Nothing to store. Give --env-file FILE and/or --variable KEY=ENVVAR.' }
    Set-TkFileText $out (($lines -join "`n") + "`n")
    Write-TkErr "Prepared $($lines.Count) key(s). Values are not shown."
}

# dockerconfig-file OUT SERVER USERNAME : write a private .dockerconfigjson.
function Invoke-TkDockerconfigFile([string[]]$A) {
    $out = $A[0]; $server = $A[1]; $user = $A[2]
    $pw = Get-TkSecretValue ([string]$global:TkOpt['password-file']) "Password or access token for $user at $server"
    if (-not $pw) { Stop-Tk $global:TkE.Args 'The password is empty.' }
    $auth = ConvertTo-TkBase64 "${user}:$pw"
    $json = '{"auths":{' + (ConvertTo-TkJsonString $server) + ':{"username":' + (ConvertTo-TkJsonString $user) + ',"password":' + (ConvertTo-TkJsonString $pw) + ',"auth":' + (ConvertTo-TkJsonString $auth) + '}}}'
    Set-TkFileText $out ($json + "`n")
    $pw = $null; $auth = $null; $json = $null
}

# secret-patch-file OUT KEY : write a private merge patch that sets one key.
function Invoke-TkSecretPatchFile([string[]]$A) {
    $out = $A[0]; $key = $A[1]
    $valueFile = [string]$global:TkOpt['value-file']
    $gen = [string]$global:TkOpt['generate']
    if ($valueFile -and $gen) { Stop-TkUsage 'Options --value-file and --generate cannot be used together.' }
    if ($gen) {
        $b64 = ConvertTo-TkBase64 (Get-TkRandomString ([int]$gen))
    } elseif ($valueFile -and $global:TkOpt['keep-newline']) {
        if (-not (Test-Path -LiteralPath $valueFile -PathType Leaf)) { Stop-Tk $global:TkE.Args "Cannot read the value file: $valueFile" }
        $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $valueFile).ProviderPath))
    } else {
        $b64 = ConvertTo-TkBase64 (Get-TkSecretValue $valueFile "New value for key $key")
    }
    if (-not $b64) { Stop-Tk $global:TkE.Args 'The new value is empty.' }
    Set-TkFileText $out ('{"data":{' + (ConvertTo-TkJsonString $key) + ':"' + $b64 + '"}}' + "`n")
    $b64 = $null
}
