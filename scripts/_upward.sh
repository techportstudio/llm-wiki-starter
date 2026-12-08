# Shared helpers for register-project, new-lesson and send-upward. Sourced, not run.
# The upward format matches the central Second Brain inbox templates
# (inbox/_TEMPLATE.md for lessons, inbox/_TEMPLATE-register.md for projects).

# Value of a key under "project:" in config.yaml (name, type, created).
cfg_project() {
  awk -v key="$1" '
    /^project:/ { f = 1; next }
    /^[^ #]/    { f = 0 }
    f && $0 ~ "^  " key ":" {
      sub("^  " key ": *", ""); sub(/ +#.*/, ""); gsub(/"/, ""); print; exit
    }' config.yaml
}

# central_inbox.path from config.yaml (empty if not set).
cfg_inbox() {
  awk '
    /^central_inbox:/ { f = 1; next }
    /^[^ #]/          { f = 0 }
    f && /^  path:/ {
      sub(/^  path: */, ""); sub(/ +#.*/, ""); gsub(/"/, ""); print; exit
    }' config.yaml
}

# Personal settings file, outside every repo: one line "central_inbox=DIR".
# Written by scripts/link-second-brain. LLM_WIKI_SETTINGS overrides the location.
user_settings_file() {
  printf '%s' "${LLM_WIKI_SETTINGS:-$HOME/.llm-wiki/settings}"
}

# Second Brain inbox saved for all projects: LLM_WIKI_CENTRAL_INBOX, else the
# settings file (empty if neither is set).
user_inbox() {
  if [ -n "${LLM_WIKI_CENTRAL_INBOX:-}" ]; then printf '%s' "$LLM_WIKI_CENTRAL_INBOX"; return; fi
  local f; f="$(user_settings_file)"
  [ -f "$f" ] && sed -n 's/^central_inbox=//p' "$f" | tail -n 1 | tr -d '\r'
  return 0
}

# The inbox this project uses: config.yaml first, then the personal setting.
resolve_inbox() {
  local v; v="$(cfg_inbox)"
  [ -n "$v" ] || v="$(user_inbox)"
  printf '%s' "$v"
}

# Set central_inbox.path in a config.yaml ($1) to $2. Only touches that one line.
set_cfg_inbox() {
  local tmp="$1.tmp.$$"
  INBOX_VALUE="$2" awk '
    /^central_inbox:/ { f = 1; print; next }
    /^[^ #]/          { f = 0 }
    f && /^  path:/   { print "  path: \"" ENVIRON["INBOX_VALUE"] "\"   # linked automatically; edit to change"; next }
    { print }' "$1" > "$tmp" && cat "$tmp" > "$1" && rm -f "$tmp"
}

# Mark the "Central inbox path" decision in a status.md ($1) as linked to $2.
mark_status_inbox() {
  [ -f "$1" ] || return 0
  local tmp="$1.tmp.$$"
  INBOX_VALUE="$2" TODAY_VALUE="$(date +%Y-%m-%d)" awk '
    /^\| Central inbox path for upward proposals \|/ {
      print "| Central inbox path for upward proposals | `" ENVIRON["INBOX_VALUE"] "` | LINKED " ENVIRON["TODAY_VALUE"] " |"; next }
    { print }' "$1" > "$tmp" && cat "$tmp" > "$1" && rm -f "$tmp"
}

# Absolute folder path with forward slashes (C:/... under Git Bash on Windows).
abs_dir() {
  ( cd "$1" && { pwd -W 2>/dev/null || pwd -P; } )
}

# Lowercase, hyphen-separated, letters and digits only.
slugify() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//'
}

# Stop if run inside the kit itself instead of a project made by new-project.
require_project() {
  case "$(cfg_project name)" in
    ""|*"{{"*) echo "$(basename "$0"): run this inside a project made by scripts/new-project" >&2; exit 1 ;;
  esac
}
