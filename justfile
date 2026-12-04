set shell := ["bash", "-euo", "pipefail", "-c"]

tf_dir := env_var("HOME") + "/k8s-5nodes"
kubespray_dir := env_var("HOME") + "/kubespray"
inventory_dir := kubespray_dir + "/inventory/mycluster"
ssh_key := env_var("HOME") + "/.ssh/id_ed25519"

# List all available cluster commands
default:
    @just --list

# Provision GCP VMs, sync inventory, and deploy Kubernetes
up:
    @echo "==> 1. Provisioning GCP infrastructure with Terraform..."
    cd {{tf_dir}} && terraform init -upgrade=false && terraform apply -auto-approve

    @echo "==> 2. Syncing Kubespray config and generating fresh inventory.ini..."
    mkdir -p {{inventory_dir}}
    cp -r {{tf_dir}}/kubespray-config/inventory/mycluster/* {{inventory_dir}}/
    terraform -chdir={{tf_dir}} output -raw kubespray_inventory > {{inventory_dir}}/inventory.ini

    @echo "==> 3. Waiting for SSH on all 5 nodes..."
    until {{kubespray_dir}}/venv/bin/ansible -i {{inventory_dir}}/inventory.ini all -m ping >/dev/null 2>&1; do \
        echo "VMs still booting, retrying in 10s..."; \
        sleep 10; \
    done

    @echo "==> 4. Deploying Kubernetes cluster with Kubespray..."
    cd {{kubespray_dir}} && ./venv/bin/ansible-playbook -i {{inventory_dir}}/inventory.ini --become --become-user=root cluster.yml
    @just status

# Check Kubernetes node status on master
status:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! terraform -chdir="{{tf_dir}}" state list 2>/dev/null | grep -q "google_compute_instance"; then
        echo "Cluster is currently DOWN (no active GCP VMs). Run 'just up' to deploy."
        exit 0
    fi
    MASTER_IP=$(awk '/^master /{split($2,a,"="); print a[2]}' "{{inventory_dir}}/inventory.ini")
    ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i "{{ssh_key}}" "bidin@$MASTER_IP" "sudo kubectl get nodes -o wide"

# Destroy all GCP VMs and networking resources
down:
    @echo "==> Destroying GCP infrastructure..."
    cd {{tf_dir}} && terraform destroy -auto-approve