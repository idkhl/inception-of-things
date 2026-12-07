#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFS_DIR="$(cd "${SCRIPT_DIR}/../confs" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
CLUSTER_NAME="iot-cluster"

if ! command -v helm >/dev/null 2>&1; then
  echo "[*] Installing Helm..."
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
else
  echo "[*] Helm is already installed."
fi

if ! command -v k3d >/dev/null 2>&1 || ! k3d cluster list --no-headers | awk '{print $1}' | grep -qx "${CLUSTER_NAME}"; then
  echo "[*] Part 3 cluster '${CLUSTER_NAME}' not found. Starting Part 3 setup first..."
  bash "${REPO_ROOT}/p3/scripts/start.sh"
fi

kubectl config use-context "k3d-${CLUSTER_NAME}" >/dev/null

echo "[*] Creating namespace 'gitlab'..."
kubectl create namespace gitlab --dry-run=client -o yaml | kubectl apply -f -

echo "[*] Adding official GitLab Helm repository..."
helm repo add gitlab https://charts.gitlab.io/ >/dev/null 2>&1 || true
helm repo update

echo "[*] Deploying GitLab CE into namespace 'gitlab' (this may take several minutes)..."
helm upgrade --install gitlab gitlab/gitlab \
  --namespace gitlab \
  -f "${CONFS_DIR}/gitlab-values.yaml" \
  --timeout 15m

echo "[*] Waiting for GitLab webservice to be ready..."
kubectl rollout status deployment/gitlab-webservice-default -n gitlab --timeout=600s

if ! grep -qE '[[:space:]]gitlab\.local([[:space:]]|$)' /etc/hosts; then
  echo "[*] Adding '127.0.0.1 gitlab.local' to /etc/hosts..."
  echo "127.0.0.1 gitlab.local" | sudo tee -a /etc/hosts >/dev/null
fi

GITLAB_PASS=$(kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 -d)

echo ""
echo "========================================"
echo " Bonus GitLab instance is ready!"
echo "========================================"
echo "GitLab UI   : http://gitlab.local:8080"
echo "Login       : root"
echo "Password    : ${GITLAB_PASS}"
echo "Argo CD UI  : http://localhost:8080"
echo ""
echo "Next steps:"
echo "  1. Create a public repo 'iot_idakhlao' on http://gitlab.local:8080 (as root)"
echo "  2. Clone it, copy bonus/confs/app.yaml into it, commit & push"
echo "  3. Run: bash bonus/scripts/switch_to_gitlab.sh"
echo "========================================"
