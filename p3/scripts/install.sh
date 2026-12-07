#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

if ! command -v docker >/dev/null 2>&1; then
  echo "[*] Installing Docker..."
  sudo apt-get update -y
  sudo apt-get install -y ca-certificates curl
  sudo install -m 0755 -d /etc/apt/keyrings

  # shellcheck disable=SC1091
  . /etc/os-release
  DISTRO_ID="${ID}"
  if [ "${DISTRO_ID}" != "debian" ] && [ "${DISTRO_ID}" != "ubuntu" ]; then
    DISTRO_ID="${ID_LIKE%% *}"
  fi

  sudo curl -fsSL "https://download.docker.com/linux/${DISTRO_ID}/gpg" -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc

  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/${DISTRO_ID} ${VERSION_CODENAME} stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

  sudo apt-get update -y
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo systemctl enable --now docker

  if [ "$(id -u)" -ne 0 ]; then
    sudo usermod -aG docker "${USER}"
  fi
else
  echo "[*] Docker is already installed."
fi

if ! command -v kubectl >/dev/null 2>&1; then
  echo "[*] Installing kubectl..."
  ARCH=$(dpkg --print-architecture)
  KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
  curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl" -o /tmp/kubectl
  sudo install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl
  rm -f /tmp/kubectl
else
  echo "[*] kubectl is already installed."
fi

if ! command -v k3d >/dev/null 2>&1; then
  echo "[*] Installing k3d..."
  curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
else
  echo "[*] k3d is already installed."
fi
