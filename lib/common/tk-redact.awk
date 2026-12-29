# =============================================================================
# tk-redact.awk - hide the values of Secret objects in a YAML manifest stream.
#
# Input : one or more YAML documents separated by "---" (for example the
#         output of "helm get manifest").
# Output: the same text, but in every document of kind Secret the values under
#         "data:" and "stringData:" are replaced with ***. Key names are kept.
# Portable POSIX awk. PowerShell counterpart: Hide-TkManifestSecrets.
# =============================================================================
function flush_doc(   i, secret, inblock, line) {
  secret = 0
  for (i = 1; i <= n; i++) if (doc[i] ~ /^kind:[ \t]*Secret[ \t]*$/) secret = 1
  inblock = 0
  for (i = 1; i <= n; i++) {
    line = doc[i]
    if (secret) {
      if (line ~ /^(data|stringData):/) { inblock = 1; print line; continue }
      if (inblock && line ~ /^[ \t]+[^ \t#-][^:]*:/) {
        sub(/:.*$/, ": ***", line); print line; continue
      }
      if (inblock && line ~ /^[ \t]/) continue        # continuation of a multi-line value
      if (inblock && line !~ /^[ \t]/ && line != "") inblock = 0
    }
    print line
  }
  n = 0
}
BEGIN { n = 0 }
{
  sub(/\r$/, "")
  if ($0 ~ /^---/) { flush_doc(); print; next }
  doc[++n] = $0
}
END { flush_doc() }
