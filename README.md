# 5-Node Kubernetes Cluster on GCP (Terraform + Kubespray)

## 1. Provision GCP Infrastructure (Terraform)

    terraform init
    terraform apply -auto-approve

## 2. Clone Kubespray & Copy Cluster Config

    git clone [https://github.com/kubernetes-sigs/kubespray.git](https://github.com/kubernetes-sigs/kubespray.git) ~/kubespray
    cd ~/kubespray
    python3 -m venv venv
    source venv/bin/activate
    pip install -r requirements.txt
    cp -rfp inventory/sample inventory/mycluster
    cp -r ~/k8s-5nodes/kubespray-config/inventory/mycluster/* inventory/mycluster/
    terraform -chdir=~/k8s-5nodes output -raw kubespray_inventory > inventory/mycluster/inventory.ini

## 3. Deploy Kubernetes with Ansible

    ansible -i inventory/mycluster/inventory.ini all -m ping
    ansible-playbook -i inventory/mycluster/inventory.ini --become --become-user=root cluster.yml
