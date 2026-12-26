#!/usr/bin/env bash
# Read-only machine checks. Exit 1 if a required tool is missing.
missing=0
green='' red='' dim='' reset=''
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
  green=$'\033[32m' red=$'\033[31m' dim=$'\033[2m' reset=$'\033[0m'
fi

has() { command -v "$1" >/dev/null 2>&1; }

# Keep status labels aligned even when colors are enabled.
row() {
  printf '  %s%-8s%s %-12s %s\n' "$1" "$2" "$reset" "$3" "$4"
}

required() {
  if has "$1"; then
    row "$green" ok "$1" "$2"
  else
    row "$red" MISSING "$1" "$2"
    missing=$((missing + 1))
  fi
}

printf 'Lean Programming / Machine check\n\nTools\n'
required git 'Version control'
required tar 'Review snapshots'
node_version=$(node -p 'process.versions.node' 2>/dev/null)
if [[ ${node_version%%.*} =~ ^[0-9]+$ ]] && (( ${node_version%%.*} >= 20 )); then
  row "$green" ok node "v$node_version"
else
  row "$red" MISSING node "Requires Node.js 20+${node_version:+ (found v$node_version)}"
  missing=$((missing + 1))
fi
required uv 'Release screenshots'

printf '\nAgent CLIs\n'
agents=()
for cli in claude agy codex; do
  if has "$cli"; then
    row "$green" ok "$cli" "$(command -v "$cli")"
    agents+=("$cli")
  else
    row "$dim" absent "$cli" 'Not on PATH'
  fi
done

printf '\n'
case ${#agents[@]} in
  0) printf 'MISSING  Install a driver (claude, agy or codex) and a reviewer CLI.\n'
     missing=$((missing + 1)) ;;
  1) if [[ ${agents[0]} == agy ]]; then
       printf 'The Antigravity driver needs claude or codex for review.\n'
     elif [[ ${GATE_SAME_VENDOR:-} == 1 ]]; then
       printf 'Same-vendor review enabled in a fresh %s session.\n' "${agents[0]}"
     else
       printf 'Install a second CLI for review or opt in with GATE_SAME_VENDOR=1.\n'
     fi ;;
  *) printf 'Multiple CLIs found for cross-vendor review.\n' ;;
esac

if ! has uv; then
  printf 'For screenshots, install uv and run the Chromium setup command in the README.\n'
fi
if (( missing )); then
  printf 'Setup incomplete (%d missing)\n' "$missing"
  exit 1
fi
printf 'Machine tools found. See the README for plugin and Chromium setup.\n'
