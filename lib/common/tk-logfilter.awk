# =============================================================================
# tk-logfilter.awk - filter and mask log lines (portable POSIX awk).
#
# Input : log lines on standard input.
# Output: the lines that pass the filters, with credentials masked.
# Settings come from the environment:
#   TK_L_SEARCH   keep only lines matching this regular expression
#   TK_L_EXCLUDE  drop lines matching this regular expression
#   TK_L_LEVEL    keep only lines matching this regular expression (severity)
#   TK_L_MASK     1 = replace values that look like credentials with ***
#   TK_L_JSON     1 = print each line as a JSON string element (with commas)
# Matching is case-insensitive. Lib counterpart: Tk.Logs.ps1 (same rules).
# =============================================================================
function jesc(s,   out, j, c, n) {
  out = ""; n = length(s)
  for (j = 1; j <= n; j++) {
    c = substr(s, j, 1)
    if (c == "\\") out = out "\\\\"
    else if (c == "\"") out = out "\\\""
    else if (c == "\t") out = out "\\t"
    else if (c == "\r") out = out "\\r"
    else if (c < " ") out = out ""
    else out = out c
  }
  return out
}
# Replace the value that follows every match of KEYRE with ***.
# The value ends at a blank, quote, comma, semicolon or ampersand.
function mask_after(line, keyre,   out, low, s, e, v) {
  out = ""
  while (1) {
    low = tolower(line)
    if (!match(low, keyre)) break
    s = RSTART; e = RSTART + RLENGTH
    v = substr(line, e)
    if (match(v, /^[^ \t"',;&]+/)) {
      out = out substr(line, 1, e - 1) "***"
      line = substr(v, RLENGTH + 1)
    } else {
      out = out substr(line, 1, e - 1)
      line = v
    }
  }
  return out line
}
function mask_jwt(line,   out) {
  out = ""
  while (match(line, /eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*/)) {
    out = out substr(line, 1, RSTART - 1) "eyJ***"
    line = substr(line, RSTART + RLENGTH)
  }
  return out line
}
BEGIN {
  search = tolower(ENVIRON["TK_L_SEARCH"]); exclude = tolower(ENVIRON["TK_L_EXCLUDE"])
  level = tolower(ENVIRON["TK_L_LEVEL"]); domask = (ENVIRON["TK_L_MASK"] == "1")
  json = (ENVIRON["TK_L_JSON"] == "1"); n = 0
}
{
  sub(/\r$/, "")
  low = tolower($0)
  if (search != "" && low !~ search) next
  if (exclude != "" && low ~ exclude) next
  if (level != "" && low !~ level) next
  line = $0
  if (domask) {
    line = mask_jwt(line)
    line = mask_after(line, "bearer ")
    line = mask_after(line, "(password|passwd|pwd|secret|token|api[_-]?key)[\"']?[ \t]*[=:][ \t]*[\"']?")
  }
  n++
  if (json) printf "%s    \"%s\"", (n > 1 ? ",\n" : ""), jesc(line)
  else print line
  fflush()
}
END { if (json && n > 0) printf "\n" }
