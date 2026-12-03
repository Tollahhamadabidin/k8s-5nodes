terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  credentials = file(var.credentials_file)
  project     = var.project_id
  zone        = var.zone
  region      = var.region
}

variable "instances" {
  description = "Configuration for each of the 5 Kubernetes VMs"
  type = map(object({
    machine_type = string
    disk_size    = number
    disk_type    = string
    image        = string
  }))

  default = {
    "master" = {
      machine_type = "e2-standard-2"
      disk_size    = 48
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
    "worker1" = {
      machine_type = "e2-standard-2"
      disk_size    = 28
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
    "worker2" = {
      machine_type = "e2-standard-2"
      disk_size    = 28
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
    "worker3" = {
      machine_type = "e2-standard-2"
      disk_size    = 28
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
    "worker4" = {
      machine_type = "e2-standard-2"
      disk_size    = 28
      disk_type    = "pd-balanced"
      image        = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    }
  }
}

resource "google_compute_firewall" "k8s_firewall" {
  name    = "k8s-cluster-allow-all"
  network = var.network

  allow {
    protocol = "icmp"
  }

  allow {
    protocol = "tcp"
    ports    = ["22", "80", "443", "6443", "2379-2380", "10250-10259", "30000-32767"]
  }

  allow {
    protocol = "udp"
    ports    = ["8472", "30000-32767"]
  }

  allow {
    protocol = "ipip"
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["k8s-node"]
}

resource "google_compute_router" "nat_router" {
  name    = "k8s-nat-router"
  region  = var.region
  network = var.network
}

resource "google_compute_router_nat" "nat" {
  name                               = "k8s-nat-gateway"
  router                             = google_compute_router.nat_router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

resource "google_compute_instance" "vms" {
  for_each     = var.instances
  name         = each.key
  machine_type = each.value.machine_type
  zone         = var.zone
  tags         = ["k8s-node"]

  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = each.value.image
      size  = each.value.disk_size
      type  = each.value.disk_type
    }
  }

  network_interface {
    network = var.network
    dynamic "access_config" {
      for_each = each.key == "master" ? [1] : []
      content {}
    }
  }

  labels = {
    environment = "dev"
    managed_by  = "terraform"
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${file(var.ssh_pub_key_path)}"
  }
}