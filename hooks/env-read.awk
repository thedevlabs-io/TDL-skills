# Reads a shell command on stdin. Prints "allow" when no reader command (cat, grep, source, ...)
# names a .env file outside the pattern argument of grep or rg.
# Prints nothing otherwise, and block-no-verify.sh then blocks. An awk error also blocks.
# Quoted text is scanned again as a command, because `bash -c "cat .env"` runs it.
# A command substitution or process substitution outside single quotes always blocks. The
# tokenizer cannot see which file the substituted text names.
# A sed or awk script gets no exemption. Both can read or run a file named in the script.

function is_env(w,   t) {
  t = w
  gsub(/[^ \t\n]*\.env\.(sample|example|template|dist)[^ \t\n]*/, "", t)
  return t ~ /\.env([^A-Za-z0-9]|$)/
}

function end_word() {
  if (has) { nw++; W[nw] = word; R[nw] = redirect_next; redirect_next = 0 }
  word = ""; has = 0
}

function end_segment() {
  end_word()
  check_segment()
  nw = 0; redirect_next = 0
}

function queue_quoted(text) {
  if (index(text, ".env")) { queued++; Q[queued] = text }
}

function letters(tool, kind) {
  if (tool == "grep") {
    if (kind == "flag") return "EFGHIJLOPRSTUVZabchilnopqrsuvwxyz"
    if (kind == "arg") return "ABCDdm"
  }
  if (tool == "rg") {
    if (kind == "flag") return "0FHILNPSUVabchilnopqsuvwxz."
    if (kind == "arg") return "ABCEMTdgjmrt"
  }
  return ""
}

function long_flag(tool, w) {
  if (tool == "grep") return w ~ /^--(recursive|dereference-recursive|line-number|ignore-case|count|files-with-matches|files-without-match|invert-match|word-regexp|line-regexp|fixed-strings|extended-regexp|basic-regexp|perl-regexp|no-filename|with-filename|only-matching|quiet|silent|no-messages|text|null|null-data|byte-offset|color|colour|initial-tab)$/
  if (tool == "rg") return w ~ /^--(hidden|no-ignore|files|fixed-strings|ignore-case|smart-case|case-sensitive|line-number|no-line-number|count|files-with-matches|files-without-match|invert-match|word-regexp|line-regexp|only-matching|json|multiline|pcre2|follow|heading|no-heading|vimgrep|with-filename|no-filename|quiet|no-messages|text|search-zip)$/
  return 0
}

# Returns 1 when the option word gives the pattern, so no positional word is the pattern.
# grep accepts an unambiguous prefix of a long option, so `--rege=KEY` is `--regexp=KEY`.
# An unknown letter in a short-flag bundle does not stop the scan. It can be a flag that
# only one grep has, such as -O on macOS.
function gives_pattern(tool, w,   name, i, c) {
  if (w ~ /^--./) {
    name = substr(w, 3); sub(/=.*/, "", name)
    if (name == "") return 0
    if (tool == "rg" && name == "files") return 1
    return index("regexp", name) == 1 || index("file", name) == 1
  }
  for (i = 2; i <= length(w); i++) {
    c = substr(w, i, 1)
    if (c == "e" || c == "f") return 1
    if (index(letters(tool, "arg"), c)) return 0
  }
  return 0
}

# Sets next_pattern, next_arg or pattern_done for one option word of a pattern-taking tool.
function read_option(tool, w,   i, c, rest, name) {
  if (w ~ /^--/ && gives_pattern(tool, w)) {
    pattern_done = 1; name = substr(w, 3)
    if (name ~ /=/ || name == "files") return
    if (index("regexp", name) == 1) next_pattern = 1; else next_arg = 1
    return
  }
  if (w ~ /^--[^=]+=/) return
  if (w ~ /^--/) {
    if (!long_flag(tool, w)) { next_arg = 1; pattern_done = 1 }
    return
  }
  for (i = 2; i <= length(w); i++) {
    c = substr(w, i, 1); rest = substr(w, i + 1)
    if (c == "e") { pattern_done = 1; if (rest == "") next_pattern = 1; return }
    if (c == "f") { pattern_done = 1; if (rest == "") next_arg = 1; return }
    if (index(letters(tool, "arg"), c)) { if (rest == "") next_arg = 1; return }
    if (!index(letters(tool, "flag"), c)) { next_arg = 1; pattern_done = 1; return }
  }
}

# grep and rg take options after positional words, so `grep .env -e KEY` reads .env.
# Look at every word before the first "--" that ends the options. A word that an option
# consumes also counts, because the tokenizer cannot know every option that takes a value.
function pattern_in_options(start, tool,   i, w, found) {
  next_pattern = 0; next_arg = 0; found = 0
  for (i = start + 1; i <= nw; i++) {
    w = W[i]
    if (w ~ /^-./ && gives_pattern(tool, w)) found = 1
    if (R[i]) continue
    if (next_pattern || next_arg) { next_pattern = 0; next_arg = 0; continue }
    if (w == "--") break
    if (w ~ /^-./) read_option(tool, w)
  }
  return found
}

function check_segment(   i, start, tool, w, endopts) {
  start = 0
  for (i = 1; i <= nw; i++) {
    if (W[i] ~ /^(cat|less|more|head|tail|bat|nl|grep|rg|awk|sed|xxd|od|strings|source|\.)$/) { start = i; break }
  }
  if (!start) return
  tool = W[start]
  if (tool !~ /^(grep|rg)$/) tool = ""
  pattern_done = (tool != "") ? pattern_in_options(start, tool) : 0
  next_pattern = 0; next_arg = 0; endopts = 0
  for (i = start + 1; i <= nw; i++) {
    w = W[i]
    if (R[i]) { if (is_env(w)) reads = 1; continue }
    if (next_pattern) { next_pattern = 0; continue }
    if (next_arg) { next_arg = 0; if (is_env(w)) reads = 1; continue }
    if (!endopts && w == "--") { endopts = 1; continue }
    if (!endopts && w ~ /^-./) {
      if (is_env(w)) reads = 1
      else if (tool != "") read_option(tool, w)
      continue
    }
    if (tool != "" && !pattern_done) { pattern_done = 1; continue }
    if (is_env(w)) reads = 1
  }
}

function redirect_op(s, i,   c, op) {
  if (has && word ~ /^[0-9]+$/ && !quoted) { word = ""; has = 0 }
  end_word()
  op = ""
  while (i <= length(s) && index("<>&|", (c = substr(s, i, 1)))) { op = op c; i++ }
  if (op ~ /&$/) { while (i <= length(s) && substr(s, i, 1) ~ /[0-9-]/) i++ }
  else redirect_next = 1
  return i
}

function substitutes(s, i,   c) {
  c = substr(s, i, 1)
  if (c == "`") return 1
  return index("$<>", c) && substr(s, i + 1, 1) == "("
}

function scan(s,   i, n, c, state, buf) {
  n = length(s); state = 0; word = ""; has = 0; quoted = 0; nw = 0; redirect_next = 0
  for (i = 1; i <= n; i++) {
    c = substr(s, i, 1)
    if (state == 1) {
      if (c == "\047") { state = 0; queue_quoted(buf) } else { word = word c; buf = buf c }
      continue
    }
    if (state == 2) {
      if (c == "\\" && i < n && index("$`\"\\\n", substr(s, i + 1, 1))) { i++; c = substr(s, i, 1) }
      else if (c == "\"") { state = 0; queue_quoted(buf); continue }
      else if (substitutes(s, i)) { reads = 1; return }
      word = word c; buf = buf c
      continue
    }
    if (c == "\047" || c == "\"") { state = (c == "\"") ? 2 : 1; has = 1; quoted = 1; buf = ""; continue }
    if (c == "\\") { i++; if (substr(s, i, 1) != "\n") { word = word substr(s, i, 1); has = 1 } continue }
    if (c == " " || c == "\t") { end_word(); quoted = 0; continue }
    if (substitutes(s, i)) { reads = 1; return }
    if (c == "<" || c == ">" || (c == "&" && substr(s, i + 1, 1) == ">")) { i = redirect_op(s, i) - 1; quoted = 0; continue }
    if (index("\n;|&()`", c)) { end_segment(); quoted = 0; continue }
    word = word c; has = 1
  }
  if (state != 0) queue_quoted(buf)
  end_segment()
}

{ cmd = cmd (NR > 1 ? "\n" : "") $0 }

END {
  queued = 1; Q[1] = cmd
  for (done = 1; done <= queued && !reads; done++) scan(Q[done])
  if (!reads) print "allow"
}
