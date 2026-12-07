#!/bin/sh
set -eu

SERVER_IP="192.168.56.110"
WORKER_IP="192.168.56.111"
TOKEN_FILE="/vagrant/node-token"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl

IFACE=$(ip -o -4 addr show | awk -v ip="${WORKER_IP}" 'index($4, ip "/") == 1 {print $2; exit}')
if [ -z "${IFACE}" ]; then
  echo "Error: could not find network interface for ${WORKER_IP}" >&2
  exit 1
fi

i=0
while [ ! -s "${TOKEN_FILE}" ]; do
  i=$((i + 1))
  if [ "${i}" -gt 60 ]; then
    echo "Error: timed out waiting for ${TOKEN_FILE}" >&2
    exit 1
  fi
  sleep 2
done

NODE_TOKEN=$(cat "${TOKEN_FILE}")

curl -sfL https://get.k3s.io | K3S_URL="https://${SERVER_IP}:6443" K3S_TOKEN="${NODE_TOKEN}" sh -s - agent \
  --node-ip "${WORKER_IP}" \
  --flannel-iface "${IFACE}"
