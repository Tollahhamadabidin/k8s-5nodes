output "vm_details" {
  value = {
    for name, vm in google_compute_instance.vms :
    name => {
      name       = vm.name
      network_ip = vm.network_interface[0].network_ip
      public_ip  = length(vm.network_interface[0].access_config) > 0 ? vm.network_interface[0].access_config[0].nat_ip : "none (via master jump)"
    }
  }
}

output "kubespray_inventory" {
  value = <<-EOT
[all]
master  ansible_host=${google_compute_instance.vms["master"].network_interface[0].access_config[0].nat_ip} ip=${google_compute_instance.vms["master"].network_interface[0].network_ip} etcd_member_name=etcd1 ansible_ssh_common_args='-o StrictHostKeyChecking=no'
worker1 ansible_host=${google_compute_instance.vms["worker1"].network_interface[0].network_ip} ip=${google_compute_instance.vms["worker1"].network_interface[0].network_ip}
worker2 ansible_host=${google_compute_instance.vms["worker2"].network_interface[0].network_ip} ip=${google_compute_instance.vms["worker2"].network_interface[0].network_ip}
worker3 ansible_host=${google_compute_instance.vms["worker3"].network_interface[0].network_ip} ip=${google_compute_instance.vms["worker3"].network_interface[0].network_ip}
worker4 ansible_host=${google_compute_instance.vms["worker4"].network_interface[0].network_ip} ip=${google_compute_instance.vms["worker4"].network_interface[0].network_ip}

[all:vars]
ansible_user=${var.ssh_user}
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ProxyCommand="ssh -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ControlMaster=auto -o ControlPath=/tmp/ansible-ssh-%h-%p-%r -o ControlPersist=60s -W %h:%p ${var.ssh_user}@${google_compute_instance.vms["master"].network_interface[0].access_config[0].nat_ip}"'

[kube_control_plane]
master

[etcd]
master

[kube_node]
worker1
worker2
worker3
worker4

[calico_rr]

[k8s_cluster:children]
kube_control_plane
kube_node
calico_rr
EOT
}