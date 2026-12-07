# Inception-of-Things (IoT)

A hands-on **Kubernetes** and **GitOps** infrastructure project (42 School DevOps specialization) progressing from Vagrant-provisioned K3s clusters and Ingress routing to automated continuous delivery with **K3d**, **ArgoCD**, and **GitLab**.

## Project Overview

| Part | Stack | Objective |
| :--- | :--- | :--- |
| **Part 1 (`p1/`)** | Vagrant, VirtualBox, K3s | Provision two Linux VMs — a K3s controller (`idakhlaoS`) and a K3s worker node (`idakhlaoSW`) — connected over a private network. |
| **Part 2 (`p2/`)** | Vagrant, K3s, Kubernetes Ingress | Deploy three web applications on a single-node K3s cluster (including multi-replica scaling) with host-based Ingress routing (`app1.com`, `app2.com`, and default fallback `app3`). |
| **Part 3 (`p3/`)** | Docker, K3d, ArgoCD | Run a lightweight Kubernetes cluster inside Docker (`k3d`), install **ArgoCD**, and set up automated GitOps sync from a GitHub repository (`v1` → `v2` rollout). |
| **Bonus (`bonus/`)** | Helm, GitLab, ArgoCD | Deploy a self-hosted **GitLab** instance inside the local K3d cluster and wire it directly into ArgoCD for a 100% local GitOps pipeline. |

## Prerequisites

- **Part 1 & 2:** Vagrant, VirtualBox
- **Part 3 & Bonus:** Docker, `k3d`, `kubectl`, `helm`

## Usage

### Part 1 — Two-Node K3s Cluster

```bash
cd p1
vagrant up
vagrant ssh idakhlaoS -c "kubectl get nodes -o wide"
```

### Part 2 — K3s with Multi-App Ingress

```bash
cd p2
vagrant up
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl http://192.168.56.110
```

### Part 3 — K3d & ArgoCD GitOps

```bash
bash p3/scripts/start.sh
```

Installs Docker, `kubectl`, and `k3d` if missing, creates the K3d cluster, creates the `argocd` and `dev` namespaces, installs and exposes ArgoCD (`http://localhost:8080`), and applies the ArgoCD `Application` manifest (`p3/confs/argo.yaml`). The deployed application is reachable on `http://localhost:8888/`.

### Bonus — Local GitLab + ArgoCD

Helm values for deploying GitLab inside the K3d cluster are located in `bonus/confs/gitlab-values.yaml`.

## Project Structure

```text
inception-of-things/
├── p1/      # Vagrantfile + K3s server & worker provisioning scripts
├── p2/      # Vagrantfile + Kubernetes Deployments, Services & Ingress
├── p3/      # K3d setup script + ArgoCD manifests
└── bonus/   # Self-hosted GitLab Helm configuration
```
