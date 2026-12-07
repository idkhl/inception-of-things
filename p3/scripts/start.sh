#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFS_DIR="$(cd "${SCRIPT_DIR}/../confs" && pwd)"
CLUSTER_NAME="iot-cluster"
SKIP_INSTALL=false

if [ "${1:-}" = "--skip-install" ]; then
  SKIP_INSTALL=true
fi

if [ "${SKIP_INSTALL}" = false ]; then
  bash "${SCRIPT_DIR}/install.sh"
fi

if ! docker info >/dev/null 2>&1; then
  if [ "${SKIP_INSTALL}" = false ] && id -nG "${USER}" | grep -qw docker; then
    echo "[*] Activating docker group for current session..."
    exec sg docker -c "bash '${SCRIPT_DIR}/start.sh' --skip-install"
  fi
  echo "Error: cannot connect to Docker daemon. Ensure Docker is running and your user is in the docker group." >&2
  exit 1
fi

if ! k3d cluster list --no-headers | awk '{print $1}' | grep -qx "${CLUSTER_NAME}"; then
  echo "[*] Creating k3d cluster '${CLUSTER_NAME}'..."
  k3d cluster create "${CLUSTER_NAME}" \
    --api-port 6550 \
    -p "8080:80@loadbalancer" \
    -p "8888:8888@loadbalancer"
else
  echo "[*] k3d cluster '${CLUSTER_NAME}' already exists."
fi

kubectl config use-context "k3d-${CLUSTER_NAME}" >/dev/null

echo "[*] Creating namespaces 'argocd' and 'dev'..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace dev --dry-run=client -o yaml | kubectl apply -f -

echo "[*] Installing Argo CD..."
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "[*] Configuring Argo CD server for HTTP Ingress..."
kubectl patch configmap argocd-cmd-params-cm -n argocd \
  --type merge \
  -p '{"data":{"server.insecure":"true"}}'
kubectl rollout restart deployment argocd-server -n argocd

echo "[*] Waiting for Argo CD components to be ready..."
kubectl rollout status deployment/argocd-redis -n argocd --timeout=300s
kubectl rollout status deployment/argocd-repo-server -n argocd --timeout=300s
kubectl rollout status deployment/argocd-server -n argocd --timeout=300s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s

echo "[*] Exposing Argo CD UI and deploying Application..."
kubectl apply -f "${CONFS_DIR}/argocd-ingress.yaml"
kubectl apply -f "${CONFS_DIR}/argo.yaml"

i=0
until kubectl -n argocd get secret argocd-initial-admin-secret >/dev/null 2>&1; do
  i=$((i + 1))
  if [ "${i}" -gt 30 ]; then
    echo "Warning: argocd-initial-admin-secret not found yet." >&2
    break
  fi
  sleep 2
done

ARGO_PASS=""
if kubectl -n argocd get secret argocd-initial-admin-secret >/dev/null 2>&1; then
  ARGO_PASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
fi

echo ""
echo "========================================"
echo " Part 3 cluster is ready!"
echo "========================================"
echo "Argo CD UI : http://localhost:8080"
echo "Login      : admin"
if [ -n "${ARGO_PASS}" ]; then
  echo "Password   : ${ARGO_PASS}"
fi
echo "App URL    : http://localhost:8888/"
echo "========================================"
