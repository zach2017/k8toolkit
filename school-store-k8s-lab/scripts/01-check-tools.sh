#!/usr/bin/env bash
# =============================================================================
# Step 01 - Check your backpack.
#
# ONE TASK: make sure the five tools this lab needs are installed and that
#           Docker is running. It changes nothing.
#
# School:  before a field trip the teacher checks everyone has shoes, lunch
#          and a permission slip. No slip, no trip.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

missing=0
check_tool() {   # check_tool <command> <where to get it>
  if command -v "$1" >/dev/null 2>&1; then
    ok "$1 is installed"
  else
    warn "$1 is missing. Get it here: $2"
    missing=$(( missing + 1 ))
  fi
}

say "Checking your backpack for the five tools"
check_tool docker   "https://docs.docker.com/get-started/get-docker/"
check_tool kind     "https://kind.sigs.k8s.io/docs/user/quick-start/#installation"
check_tool kubectl  "https://kubernetes.io/docs/tasks/tools/"
check_tool istioctl "https://istio.io/latest/docs/setup/getting-started/"
check_tool curl     "https://curl.se/download.html"
[ "$missing" -eq 0 ] || die "${missing} tool(s) missing. Install them, then run this script again."

say "Is Docker running?"
docker info >/dev/null 2>&1 \
  || die "Docker is installed but not running. Start Docker Desktop (or the docker service) and try again."
ok "Docker is running"

say "Versions (handy when you ask someone for help)"
info "docker   : $(docker version --format '{{.Server.Version}}' 2>/dev/null || echo unknown)"
info "kind     : $(kind version 2>/dev/null || echo unknown)"
info "kubectl  : $(kubectl version --client 2>/dev/null | sed -n '1p' || echo unknown)"
info "istioctl : $(istioctl version --remote=false 2>/dev/null | sed -n '1p' || echo unknown)"

say "Does Docker have enough memory?"
mem_bytes="$(docker info --format '{{.MemTotal}}' 2>/dev/null || echo 0)"
case "$mem_bytes" in
  ''|*[!0-9]*) mem_bytes=0 ;;
esac
mem_gb=$(( mem_bytes / 1024 / 1024 / 1024 ))
if [ "$mem_gb" -lt 6 ]; then
  warn "Docker has about ${mem_gb} GB of memory. This lab runs 4 nodes plus Istio and likes 8 GB.
     In Docker Desktop: Settings > Resources > Memory."
else
  ok "Docker has about ${mem_gb} GB of memory"
fi

echo
ok "Backpack is packed. Next: ./02-create-cluster.sh"
