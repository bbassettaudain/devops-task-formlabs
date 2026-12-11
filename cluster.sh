#!/bin/bash
# Start the main minikube cluster if it isn't running, then print a URL
# for the helloapp Service.
#
# Usage: ./cluster.sh [namespace]    (default namespace: helloapp)
#
# With the Docker driver on macOS, the URL is a tunnel through this process,
# so it only works while the script keeps running. Press Ctrl-C to close it.
set -euo pipefail

PROFILE=minikube
NAMESPACE="${1:-helloapp}"

if minikube status -p "$PROFILE" >/dev/null 2>&1; then
  echo "minikube is already running."
else
  echo "Starting minikube..."
  minikube start -p "$PROFILE" --driver=docker
fi

if ! kubectl --context "$PROFILE" -n "$NAMESPACE" get service helloapp >/dev/null 2>&1; then
  echo "No helloapp Service in namespace '$NAMESPACE' yet." >&2
  echo "Deploy it with Argo CD first, or pass another namespace, e.g. $0 helloapp-scratch" >&2
  exit 1
fi

echo "helloapp URL (namespace $NAMESPACE):"
exec minikube service helloapp -p "$PROFILE" -n "$NAMESPACE" --url
