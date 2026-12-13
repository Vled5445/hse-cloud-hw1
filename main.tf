terraform {
  required_version = ">= 1.5, < 2.0"
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.140"
    }
  }
}

variable "cloud_id" { type = string }
variable "folder_id" { type = string }
variable "image_family" {
  type    = string
  default = "ubuntu-2404-lts"
}
variable "ssh_public_key_path" { type = string }
variable "ssh_source_cidr" {
  type = string
  validation {
    condition     = can(cidrnetmask(var.ssh_source_cidr)) && endswith(var.ssh_source_cidr, "/32")
    error_message = "Use one trusted IPv4 address in /32 notation."
  }
}
variable "zone" {
  type    = string
  default = "ru-central1-a"
}
variable "prefix" {
  type    = string
  default = "hse-tf-lab1"
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}

data "yandex_compute_image" "ubuntu" {
  family    = var.image_family
  folder_id = "standard-images"
}

resource "yandex_vpc_network" "lab" {
  name = "${var.prefix}-network"
}

resource "yandex_vpc_subnet" "lab" {
  name           = "${var.prefix}-subnet"
  zone           = var.zone
  network_id     = yandex_vpc_network.lab.id
  v4_cidr_blocks = ["10.30.10.0/24"]
}

resource "yandex_vpc_security_group" "lab" {
  name       = "${var.prefix}-ssh"
  network_id = yandex_vpc_network.lab.id
  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.ssh_source_cidr]
  }
  egress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    protocol       = "UDP"
    port           = 53
    v4_cidr_blocks = ["10.30.10.2/32"]
  }
  egress {
    protocol       = "TCP"
    port           = 53
    v4_cidr_blocks = ["10.30.10.2/32"]
  }
}

resource "yandex_compute_instance" "lab" {
  name        = "${var.prefix}-vm"
  platform_id = "standard-v3"
  zone        = var.zone

  scheduling_policy {
    preemptible = true
  }

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 2
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-hdd"
      size     = 15
    }
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.lab.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.lab.id]
  }
  metadata = {
    user-data = sensitive("#cloud-config\n${yamlencode({
      users = [{
        name                = "ubuntu"
        shell               = "/bin/bash"
        groups              = ["sudo"]
        sudo                = "ALL=(ALL) NOPASSWD:ALL"
        lock_passwd         = true
        ssh_authorized_keys = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
      }]
      ssh_pwauth = false
      packages   = ["curl"]
      write_files = [{
        path        = "/usr/local/sbin/setup-hse-code-server"
        owner       = "root:root"
        permissions = "0755"
        content     = file("${path.module}/setup-code-server.sh")
      }]
      runcmd = [["/usr/local/sbin/setup-hse-code-server"]]
    })}")
  }
}

output "public_ipv4" {
  value = yandex_compute_instance.lab.network_interface[0].nat_ip_address
}
