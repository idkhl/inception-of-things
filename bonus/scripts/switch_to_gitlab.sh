#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFS_DIR="$(cd "${SCRIPT_DIR}/../confs" && pwd)"
CLUSTER_NAME="iot-cluster"

kubectl config use-context "k3d-${CLUSTER_NAME}" >/dev/null

if [ -n "${1:-}" ]; then
  REPO_PATH="${1#/}"
  REPO_URL="http://gitlab-webservice-default.gitlab.svc.cluster.local:8181/${REPO_PATH}"
  echo "[*] Switching Argo CD Application 'iot-app' to local GitLab repo: ${REPO_URL}"
  sed "s|repoURL: .*|repoURL: '${REPO_URL}'|" "${CONFS_DIR}/argo-gitlab.yaml" | kubectl apply -f -
else
  echo "[*] Switching Argo CD Application 'iot-app' to local GitLab (${CONFS_DIR}/argo-gitlab.yaml)..."
  kubectl apply -f "${CONFS_DIR}/argo-gitlab.yaml"
fi

echo ""
echo "Argo CD is now configured to sync from your local GitLab repository."
echo "Check Argo CD UI at http://localhost:8080 and test with: curl http://localhost:8888/"
