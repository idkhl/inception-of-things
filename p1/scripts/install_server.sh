#!/bin/sh
set -eu

SERVER_IP="192.168.56.110"
TOKEN_FILE="/var/lib/rancher/k3s/server/node-token"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl

IFACE=$(ip -o -4 addr show | awk -v ip="${SERVER_IP}" 'index($4, ip "/") == 1 {print $2; exit}')
if [ -z "${IFACE}" ]; then
  echo "Error: could not find network interface for ${SERVER_IP}" >&2
  exit 1
fi

curl -sfL https://get.k3s.io | sh -s - server \
  --write-kubeconfig-mode 644 \
  --node-ip "${SERVER_IP}" \
  --bind-address "${SERVER_IP}" \
  --advertise-address "${SERVER_IP}" \
  --flannel-iface "${IFACE}"

i=0
while [ ! -s "${TOKEN_FILE}" ]; do
  i=$((i + 1))
  if [ "${i}" -gt 60 ]; then
    echo "Error: timed out waiting for ${TOKEN_FILE}" >&2
    exit 1
  fi
  sleep 2
done

cat "${TOKEN_FILE}" > /vagrant/node-token
