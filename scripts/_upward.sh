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
