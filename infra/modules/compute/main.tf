resource "tls_private_key" "capstone_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_file" "private_key" {
  content         = tls_private_key.capstone_key.private_key_pem
  filename        = "${path.module}/devsecops-capstone-key.pem"
  file_permission = "0400"
}

resource "aws_key_pair" "capstone_key" {
  key_name   = "devsecops-capstone-key"
  public_key = tls_private_key.capstone_key.public_key_openssh
}

resource "aws_instance" "k8s_master" {
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id

  vpc_security_group_ids      = [var.security_group_id]
  associate_public_ip_address = true

  key_name = aws_key_pair.capstone_key.key_name

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    delete_on_termination = true
  }

  # Must install: containerd, kubelet, kubeadm, kubectl, disable swap, sysctl
  user_data = file("${path.module}/../bootstrap/k8s-node.sh")

  tags = {
    Name = "${var.cluster_name}-master"
    Role = "master"
  }

  depends_on = [local_file.private_key]
}

resource "aws_instance" "k8s_workers" {
  count         = var.worker_count
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id

  vpc_security_group_ids      = [var.security_group_id]
  associate_public_ip_address = true

  key_name = aws_key_pair.capstone_key.key_name

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    delete_on_termination = true
  }

  user_data = file("${path.module}/../bootstrap/k8s-node.sh")

  tags = {
    Name = "${var.cluster_name}-worker-${count.index + 1}"
    Role = "worker"
  }

  depends_on = [local_file.private_key]
}

resource "null_resource" "kubeadm_init_master" {
  depends_on = [aws_instance.k8s_master]

  triggers = {
    master_instance_id = aws_instance.k8s_master.id
    pod_cidr           = var.pod_cidr
    cni                = var.cni
  }

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = aws_instance.k8s_master.public_ip
    private_key = tls_private_key.capstone_key.private_key_pem
  }

  provisioner "remote-exec" {
    inline = [
      "set -eux pipefail",

      "if command -v cloud-init >/dev/null 2>&1; then sudo cloud-init status --wait; fi",

      "if [ -f /etc/kubernetes/admin.conf ]; then echo 'Master already initialized'; exit 0; fi",

      "sudo kubeadm init --apiserver-advertise-address=${aws_instance.k8s_master.private_ip} --pod-network-cidr=${var.pod_cidr}",

      "mkdir -p /home/${var.ssh_user}/.kube",
      "sudo cp -i /etc/kubernetes/admin.conf /home/${var.ssh_user}/.kube/config",
      "sudo chown ${var.ssh_user}:${var.ssh_user} /home/${var.ssh_user}/.kube/config",

      "if [ \"${var.cni}\" = \"calico\" ]; then kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml; elif [ \"${var.cni}\" = \"flannel\" ]; then kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config apply -f https://raw.githubusercontent.com/flannel-io/flannel/v0.25.4/Documentation/kube-flannel.yml; else echo \"Unsupported CNI: ${var.cni}\"; exit 1; fi",


      "kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config get pods -A || true",
      "sleep 20",

      "echo '#!/usr/bin/env bash' | sudo tee /home/${var.ssh_user}/join.sh >/dev/null",
      "echo 'set -euxo pipefail' | sudo tee -a /home/${var.ssh_user}/join.sh >/dev/null",
      "sudo kubeadm token create --print-join-command | sed 's/^/sudo /' | sudo tee -a /home/${var.ssh_user}/join.sh >/dev/null",
      "sudo chmod +x /home/${var.ssh_user}/join.sh",
      "sudo chown ${var.ssh_user}:${var.ssh_user} /home/${var.ssh_user}/join.sh",

      # Quick visibility
      "kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config get nodes -o wide || true",
      "echo 'Master init complete. join.sh created.'"
    ]
  }
}


resource "null_resource" "kubeadm_join_workers" {
  count      = length(aws_instance.k8s_workers)
  depends_on = [null_resource.kubeadm_init_master]

  triggers = {
    worker_instance_id = aws_instance.k8s_workers[count.index].id
    master_instance_id = aws_instance.k8s_master.id
  }

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = aws_instance.k8s_workers[count.index].public_ip
    private_key = tls_private_key.capstone_key.private_key_pem
  }

  provisioner "remote-exec" {
    inline = [
      "set -eux pipefail",

      "if command -v cloud-init >/dev/null 2>&1; then sudo cloud-init status --wait; fi",

      "if [ -f /etc/kubernetes/kubelet.conf ]; then echo 'Worker already joined'; exit 0; fi",

      "sudo mkdir -p /home/${var.ssh_user}/.ssh",
      "sudo chown -R ${var.ssh_user}:${var.ssh_user} /home/${var.ssh_user}/.ssh",
      "chmod 700 /home/${var.ssh_user}/.ssh",

      # Write the private key to the worker so it can scp join.sh from master
      # (For capstone labs this is OK; later you’ll replace this with SSM / private networking)
      "cat > /home/${var.ssh_user}/.ssh/capstone.pem <<'KEY'\n${replace(tls_private_key.capstone_key.private_key_pem, "\r", "")}\nKEY",
      "chmod 400 /home/${var.ssh_user}/.ssh/capstone.pem",
      "chown ${var.ssh_user}:${var.ssh_user} /home/${var.ssh_user}/.ssh/capstone.pem",

      # Fetch join.sh from master to worker
      "sudo -u ${var.ssh_user} scp -o StrictHostKeyChecking=no -i /home/${var.ssh_user}/.ssh/capstone.pem ${var.ssh_user}@${aws_instance.k8s_master.private_ip}:/home/${var.ssh_user}/join.sh /home/${var.ssh_user}/join.sh",

      "chmod +x /home/${var.ssh_user}/join.sh",

      # Join the cluster
      "sudo bash /home/${var.ssh_user}/join.sh"
    ]
  }
}

resource "null_resource" "cluster_verify" {
  depends_on = [null_resource.kubeadm_join_workers]

  triggers = {
    master_instance_id = aws_instance.k8s_master.id
  }

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = aws_instance.k8s_master.public_ip
    private_key = tls_private_key.capstone_key.private_key_pem
  }

  provisioner "remote-exec" {
    inline = [
      "set -eux pipefail",
      "kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config get nodes -o wide",
      "kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config get pods -A"
    ]
  }
}

resource "null_resource" "local_path_storage" {
  depends_on = [
    null_resource.cluster_verify
  ]

  triggers = {
    master_instance_id = aws_instance.k8s_master.id
  }

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = aws_instance.k8s_master.public_ip
    private_key = tls_private_key.capstone_key.private_key_pem
  }

  provisioner "remote-exec" {
    inline = [
      "set -eux pipefail",

      # Apply local-path-provisioner
      "kubectl --kubeconfig=/home/${var.ssh_user}/.kube/config apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/master/deploy/local-path-storage.yaml",
    ]
  }
}


/*resource "null_resource" "copy_app_files_to_master" {
  depends_on = [aws_instance.k8s_master]

  connection {
    type        = "ssh"
    user        = var.ssh_user
    host        = aws_instance.k8s_master.public_ip
    private_key = tls_private_key.capstone_key.private_key_pem
  }

  provisioner "file" {
    source      = "${path.module}/../bootstrap/seed.sql"
    destination = "/home/${var.ssh_user}/seed.sql"
  }

  # Optional legacy compose files (keep for reference)
  provisioner "file" {
    source      = "${path.module}/../bootstrap/docker-compose.yml"
    destination = "/home/${var.ssh_user}/docker-compose.yml"
  }

  provisioner "file" {
    source      = "${path.module}/../bootstrap/.env"
    destination = "/home/${var.ssh_user}/.env"
  }
}*/
