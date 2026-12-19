image_file_id = "local:import/ubuntu.qcow2"
datastore_id = "local-data"
interface_network_name = "vmbr0"

servers = {
  "k3s-master" = {
    vm_id = 20001
    ip = "192.168.26.101"
    cores = 4
    memory = 6144
    disk_gb = 40
  },

  "k3s-node1" = {
    vm_id = 20002
    ip = "192.168.26.102"
    cores = 4
    memory = 8192
    disk_gb = 60
  }
}
