# =============================================================================
# tk-format.awk - turn tab-separated rows into table, text, csv, json, yaml,
# markdown or html. Used by lib/bash/tk-output.sh. Portable POSIX awk only
# (works with the awk on macOS, mawk and gawk).
#
# Input : one row per line, cells separated by TAB.
# Settings come from environment variables (TK_F_*) so that backslashes and
# quotes in values are never re-interpreted by awk.
#
# Column transforms (header written as NAME:transform):
#   age    RFC 3339 timestamp -> 5m, 3h, 12d
#   ratio  "true,false,"      -> 1/2      (ready containers)
#   sum    "0,3,"             -> 3
#   count  "a,b,"             -> 2
#   list   "a,b,"             -> a,b
#   unq    "text \"x\""       -> text "x"   (undo Go %q quoting; keeps one line)
# =============================================================================
BEGIN {
  FS = "\t"
  fmt = ENVIRON["TK_F_FORMAT"]; if (fmt == "") fmt = "table"
  ncol = split(ENVIRON["TK_F_HEADERS"], hraw, ",")
  for (i = 1; i <= ncol; i++) {
    p = index(hraw[i], ":")
    if (p > 0) { hname[i] = substr(hraw[i], 1, p - 1); htf[i] = substr(hraw[i], p + 1) }
    else { hname[i] = hraw[i]; htf[i] = "" }
    width[i] = length(hname[i])
    key[i] = camel(hname[i])
  }
  now = ENVIRON["TK_F_NOW"] + 0
  rows = 0
}
{
  sub(/\r$/, "")
  if ($0 == "") next
  rows++
  for (i = 1; i <= ncol; i++) {
    v = $i
    gsub(/<no value>/, "", v)
    gsub(/<nil>/, "", v)
    v = transform(v, htf[i])
    cell[rows, i] = v
    if (length(v) > width[i]) width[i] = length(v)
  }
}
END {
  if (fmt == "table" || fmt == "text" || fmt == "wide") out_table()
  else if (fmt == "csv") out_csv()
  else if (fmt == "json") out_json()
  else if (fmt == "yaml") out_yaml()
  else if (fmt == "markdown") out_markdown()
  else if (fmt == "html") out_html()
  else if (fmt == "tsv") out_tsv()
  else { print "Unsupported output format: " fmt > "/dev/stderr"; exit 2 }
}

function camel(s,   n, j, parts, out, w) {
  s = tolower(s); gsub(/[^a-z0-9]+/, " ", s)
  n = split(s, parts, " "); out = ""
  for (j = 1; j <= n; j++) {
    w = parts[j]
    if (j > 1) w = toupper(substr(w, 1, 1)) substr(w, 2)
    out = out w
  }
  return out
}
function epoch(s,   y, m, d, H, M, S, era, yoe, doy, doe) {
  if (s !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/) return -1
  y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0
  H = substr(s, 12, 2) + 0; M = substr(s, 15, 2) + 0; S = substr(s, 18, 2) + 0
  if (m <= 2) y -= 1
  era = int(y / 400); yoe = y - era * 400
  doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1
  doe = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
  return (era * 146097 + doe - 719468) * 86400 + H * 3600 + M * 60 + S
}
function age(s,   e, sec) {
  if (s == "") return ""
  e = epoch(s); if (e < 0) return s
  sec = now - e; if (sec < 0) sec = 0
  if (sec < 120) return sec "s"
  if (sec < 7200) return int(sec / 60) "m"
  if (sec < 172800) return int(sec / 3600) "h"
  return int(sec / 86400) "d"
}
function unq(s,   out, j, c, n) {
  if (s !~ /^".*"$/) return s
  s = substr(s, 2, length(s) - 2); out = ""; n = length(s)
  for (j = 1; j <= n; j++) {
    c = substr(s, j, 1)
    if (c == "\\" && j < n && substr(s, j + 1, 1) == "\"") { out = out "\""; j++ }
    else out = out c
  }
  return out
}
function transform(v, tf,   n, j, parts, a, b) {
  if (tf == "") return v
  if (tf == "age") return age(v)
  if (tf == "unq") return unq(v)
  sub(/,+$/, "", v)
  if (tf == "list") return v
  n = (v == "") ? 0 : split(v, parts, ",")
  if (tf == "count") return n
  if (tf == "ratio") { a = 0; for (j = 1; j <= n; j++) if (parts[j] == "true") a++; return a "/" n }
  if (tf == "sum") { b = 0; for (j = 1; j <= n; j++) b += parts[j]; return b }
  return v
}
function jesc(s,   out, j, c, n) {
  out = ""; n = length(s)
  for (j = 1; j <= n; j++) {
    c = substr(s, j, 1)
    if (c == "\\") out = out "\\\\"
    else if (c == "\"") out = out "\\\""
    else if (c == "\t") out = out "\\t"
    else if (c == "\n") out = out "\\n"
    else if (c == "\r") out = out "\\r"
    else if (c < " ") out = out ""
    else out = out c
  }
  return out
}
function hesc(s,   out, j, c, n) {
  out = ""; n = length(s)
  for (j = 1; j <= n; j++) {
    c = substr(s, j, 1)
    if (c == "&") out = out "&amp;"
    else if (c == "<") out = out "&lt;"
    else if (c == ">") out = out "&gt;"
    else if (c == "\"") out = out "&quot;"
    else if (c == "'") out = out "&#39;"
    else out = out c
  }
  return out
}
function mesc(s,   out, j, c, n) {
  out = ""; n = length(s)
  for (j = 1; j <= n; j++) {
    c = substr(s, j, 1)
    if (c == "|") out = out "\\|"
    else out = out c
  }
  return out
}
# CSV: quote when needed and neutralise spreadsheet formulas (=, +, @, -x).
function cesc(s,   q) {
  if (s ~ /^[=+@]/ || s ~ /^-[^0-9]/) s = "'" s
  q = s
  if (q ~ /[",\n\r]/ || q ~ /^ / || q ~ / $/) { gsub(/"/, "\"\"", q); return "\"" q "\"" }
  return q
}
function pad(s, w,   f) { f = "%-" w "s"; return sprintf(f, s) }

function out_table(   r, i, line) {
  if (rows == 0) { print "No resources found." > "/dev/stderr"; return }
  line = ""
  for (i = 1; i <= ncol; i++) line = line (i < ncol ? pad(hname[i], width[i] + 2) : hname[i])
  print line
  for (r = 1; r <= rows; r++) {
    line = ""
    for (i = 1; i <= ncol; i++) line = line (i < ncol ? pad(cell[r, i], width[i] + 2) : cell[r, i])
    sub(/ +$/, "", line)
    print line
  }
}
function out_tsv(   r, i, line) {
  for (r = 1; r <= rows; r++) {
    line = ""
    for (i = 1; i <= ncol; i++) line = line (i > 1 ? "\t" : "") cell[r, i]
    print line
  }
}
function out_csv(   r, i, line) {
  line = ""
  for (i = 1; i <= ncol; i++) line = line (i > 1 ? "," : "") cesc(hname[i])
  print line
  for (r = 1; r <= rows; r++) {
    line = ""
    for (i = 1; i <= ncol; i++) line = line (i > 1 ? "," : "") cesc(cell[r, i])
    print line
  }
}
function out_json(   r, i) {
  print "{"
  print "  \"script\": \"" jesc(ENVIRON["TK_F_SCRIPT"]) "\","
  print "  \"version\": \"" jesc(ENVIRON["TK_F_VERSION"]) "\","
  print "  \"timestamp\": \"" jesc(ENVIRON["TK_F_TIME"]) "\","
  print "  \"context\": \"" jesc(ENVIRON["TK_F_CONTEXT"]) "\","
  print "  \"namespace\": \"" jesc(ENVIRON["TK_F_NAMESPACE"]) "\","
  print "  \"status\": \"OK\","
  print "  \"count\": " rows ","
  if (rows == 0) { print "  \"items\": []" }
  else {
    print "  \"items\": ["
    for (r = 1; r <= rows; r++) {
      print "    {"
      for (i = 1; i <= ncol; i++)
        print "      \"" key[i] "\": \"" jesc(cell[r, i]) "\"" (i < ncol ? "," : "")
      print "    }" (r < rows ? "," : "")
    }
    print "  ]"
  }
  print "}"
}
function out_yaml(   r, i) {
  print "script: \"" jesc(ENVIRON["TK_F_SCRIPT"]) "\""
  print "version: \"" jesc(ENVIRON["TK_F_VERSION"]) "\""
  print "timestamp: \"" jesc(ENVIRON["TK_F_TIME"]) "\""
  print "context: \"" jesc(ENVIRON["TK_F_CONTEXT"]) "\""
  print "namespace: \"" jesc(ENVIRON["TK_F_NAMESPACE"]) "\""
  print "status: \"OK\""
  print "count: " rows
  if (rows == 0) { print "items: []"; return }
  print "items:"
  for (r = 1; r <= rows; r++)
    for (i = 1; i <= ncol; i++)
      print (i == 1 ? "  - " : "    ") key[i] ": \"" jesc(cell[r, i]) "\""
}
function out_markdown(   r, i, line) {
  line = "|"; for (i = 1; i <= ncol; i++) line = line " " mesc(hname[i]) " |"
  print line
  line = "|"; for (i = 1; i <= ncol; i++) line = line " --- |"
  print line
  for (r = 1; r <= rows; r++) {
    line = "|"; for (i = 1; i <= ncol; i++) line = line " " mesc(cell[r, i]) " |"
    print line
  }
}
function out_html(   r, i) {
  print "<!DOCTYPE html>"
  print "<html lang=\"en\"><head><meta charset=\"utf-8\">"
  print "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
  print "<title>" hesc(ENVIRON["TK_F_SCRIPT"]) "</title>"
  print "<style>body{font-family:system-ui,Segoe UI,Arial,sans-serif;margin:1.5rem;color:#161616;background:#fff}"
  print "h1{font-size:1.3rem;color:#0f62fe}p.meta{color:#525252;font-size:.9rem}"
  print "table{border-collapse:collapse;width:100%}th,td{border:1px solid #c6c6c6;padding:.35rem .6rem;text-align:left;font-size:.9rem}"
  print "th{background:#0f62fe;color:#fff}tr:nth-child(even) td{background:#f4f4f4}"
  print "@media (prefers-color-scheme:dark){body{background:#161616;color:#f4f4f4}td{border-color:#525252}tr:nth-child(even) td{background:#262626}p.meta{color:#c6c6c6}}"
  print "</style></head><body>"
  print "<h1>" hesc(ENVIRON["TK_F_SCRIPT"]) "</h1>"
  print "<p class=\"meta\">" hesc(ENVIRON["TK_F_TITLE"]) "<br>Context: " hesc(ENVIRON["TK_F_CONTEXT"]) " &middot; Namespace: " hesc(ENVIRON["TK_F_NAMESPACE"]) " &middot; Generated: " hesc(ENVIRON["TK_F_TIME"]) " &middot; Rows: " rows "</p>"
  print "<table><thead><tr>"
  for (i = 1; i <= ncol; i++) print "<th>" hesc(hname[i]) "</th>"
  print "</tr></thead><tbody>"
  for (r = 1; r <= rows; r++) {
    print "<tr>"
    for (i = 1; i <= ncol; i++) print "<td>" hesc(cell[r, i]) "</td>"
    print "</tr>"
  }
  print "</tbody></table></body></html>"
}
