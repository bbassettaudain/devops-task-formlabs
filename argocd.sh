#!/bin/bash
# Install Argo CD on the local minikube cluster (or upgrade/repair it),
# register the helloapp Application, and open the Argo CD UI.
#
# Usage: ./argocd.sh [--no-app]
#   --no-app   install Argo CD only; don't apply argocd/application.yaml
#
# Safe to re-run: every step is idempotent, so running it again just
# relaunches the UI. Changing ARGOCD_VERSION and re-running upgrades Argo CD.
#
# The UI is served through a port-forward, so it only works while this
# script keeps running. Press Ctrl-C to close it. Set PORT to change the
# local port (default 8443).
set -euo pipefail

ARGOCD_VERSION=v3.6.6
PROFILE=minikube
PORT="${PORT:-8443}"

APPLY_APP=true
case "${1:-}" in
  "") ;;
  --no-app) APPLY_APP=false ;;
  *) echo "Usage: $0 [--no-app]" >&2; exit 2 ;;
esac

cd "$(dirname "$0")"

# Always target the minikube cluster, whatever kubectl's current context is.
k() { kubectl --context "$PROFILE" "$@"; }

if minikube status -p "$PROFILE" >/dev/null 2>&1; then
  echo "minikube is already running."
else
  echo "Starting minikube..."
  minikube start -p "$PROFILE" --driver=docker
fi

echo "Installing Argo CD $ARGOCD_VERSION..."
k create namespace argocd --dry-run=client -o yaml | k apply -f - >/dev/null
# Server-side apply: the CRDs are too large for client-side apply's
# last-applied annotation.
k apply -n argocd --server-side --force-conflicts \
  -f "https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml" \
  >/dev/null

echo "Waiting for Argo CD to be ready..."
for resource in $(k -n argocd get deployment,statefulset -o name); do
  k -n argocd rollout status "$resource" --timeout=300s
done

if $APPLY_APP; then
  echo "Applying the helloapp Application..."
  k apply -f argocd/application.yaml
fi

password=$(k -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' 2>/dev/null | base64 --decode || true)

echo
echo "Argo CD UI: https://localhost:$PORT (self-signed certificate)"
echo "Username:   admin"
if [[ -n "$password" ]]; then
  echo "Password:   $password"
else
  echo "Password:   initial admin secret not found (deleted after a password change?)"
fi
echo "Press Ctrl-C to close the UI."
exec kubectl --context "$PROFILE" -n argocd port-forward svc/argocd-server "$PORT:443"
