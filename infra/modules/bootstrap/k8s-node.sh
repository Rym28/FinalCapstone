#!/usr/bin/env bash
# bootstrap/k8s-node.sh
# Installs containerd + kubeadm/kubelet/kubectl and configures the OS for kubeadm.
# Works on Ubuntu 22.04/24.04.
# Run via Terraform user_data on ALL nodes (master + workers).

set -eux pipefail

echo "[+] Updating apt and installing prerequisites..."
sudo apt-get update -y
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

echo "[+] Disabling swap (required by kubelet)..."
sudo swapoff -a
sudo sed -i '/\sswap\s/s/^\(.*\)$/#\1/g' /etc/fstab

echo "[+] Loading kernel modules required by Kubernetes networking..."
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

echo "[+] Applying sysctl params required by Kubernetes networking..."
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sudo sysctl --system

echo "[+] Installing containerd..."
sudo apt-get install -y containerd
sudo mkdir -p /etc/containerd

# Generate default config
sudo containerd config default | sudo tee /etc/containerd/config.toml >/dev/null

# Use systemd cgroups (recommended for kubeadm)
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

sudo systemctl enable containerd
sudo systemctl restart containerd

echo "[+] Installing Kubernetes packages (kubeadm, kubelet, kubectl)..."
# Modern Kubernetes apt repo (pkgs.k8s.io). Using stable v1.29.
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.29/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.29/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt-get update -y
sudo apt-get install -y kubelet kubeadm kubectl

# Prevent accidental upgrades that break the cluster during labs
sudo apt-mark hold kubelet kubeadm kubectl

sudo systemctl enable kubelet

echo "[+] Node bootstrap complete."
echo "[i] kubeadm prerequisites installed: containerd + kubelet/kubeadm/kubectl"
echo "[i] Swap disabled, sysctl applied, containerd configured with SystemdCgroup=true"