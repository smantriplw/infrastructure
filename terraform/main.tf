resource "proxmox_virtual_environment_vm" "server" {
    for_each = var.servers

    name = each.key
    node_name = var.proxmox_node
    vm_id = each.value.vm_id
    tags = ["tf", "server"]
    scsi_hardware = "virtio-scsi-single"

    operating_system = {
        type = "l26"
    }

    #qemu guest agent enable
    agent {
        enabled = true
    }

    cpu {
        cores = each.value.cores
        type = "host" # set cpu model
    }

    memory {
        dedicated = each.value.memory
    }

    disk {
        datastore_id = var.datastore_id
        import_from = var.image_file_id
        interface = "scsi0"
        size = each.value.disk_gb
        iothread = true
        discard = "on"
    }

    network_device {
        bridge = var.interface_network_name
        model = "virtio"
    }

    serial_device {}

    initialization {
        datastore_id = var.datastore_id

        # set ip config
        ip_config {
            ipv4 {
                # from NOC give us /24 ipv4 block
                address = "${each.value.ip}/24"
                gateway = var.gateway
            }
        }

        # dns
        dns {
            servers = [
                "1.1.1.1",
                "1.0.0.1"
            ] # cf dns
        }

        # Setup default user
        user_account {
            username = var.vm_user
            keys = var.ssh_public_keys
        }
    }


    lifecycle {
      ignore_changes = [ 
        initialization[0].user_account[0].keys
       ]
    }
}

output "server_node_ips" {
  value = { for k, v in proxmox_virtual_environment_vm.server : k => v.ipv4_addresses }
}
