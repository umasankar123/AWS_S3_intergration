Perfect! Let’s build a **modular, production-style Ansible setup** using **roles**. This is cleaner, reusable, and each component (containerd, Kubernetes, CNI, join) is separate.

---

# 📁 Suggested Project Structure with Roles

```
ansible/
├── ansible.cfg
├── inventory.yml
├── group_vars/
│   └── all.yml
├── playbooks/
│   └── cluster-setup.yml
└── roles/
    ├── containerd/
    │   ├── tasks/main.yml
    │   └── handlers/main.yml
    ├── kubernetes/
    │   ├── tasks/main.yml
    │   └── handlers/main.yml
    ├── cni/
    │   └── tasks/main.yml
    └── join/
        └── tasks/main.yml
```

---

# 📄 group_vars/all.yml

```yaml
k8s_version: "1.30"
pod_network_cidr: "10.244.0.0/16"
flannel_manifest: "https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml"
```

---

# 📄 roles/containerd/tasks/main.yml

```yaml
---
- name: Install containerd
  apt:
    name: containerd
    state: present
    update_cache: yes

- name: Generate containerd config
  shell: |
    mkdir -p /etc/containerd
    containerd config default | tee /etc/containerd/config.toml
  args:
    creates: /etc/containerd/config.toml

- name: Configure containerd for Kubernetes
  lineinfile:
    path: /etc/containerd/config.toml
    regexp: 'SystemdCgroup\s*=\s*false'
    line: 'SystemdCgroup = true'
    backup: yes
  notify: restart containerd

- name: Start containerd service
  systemd:
    name: containerd
    state: started
    enabled: yes
```

# 📄 roles/containerd/handlers/main.yml

```yaml
---
- name: restart containerd
  systemd:
    name: containerd
    state: restarted
```

---

# 📄 roles/kubernetes/tasks/main.yml

```yaml
---
- name: Add K8s GPG key
  shell: |
    curl -fsSL https://pkgs.k8s.io/core:/stable:/v{{ k8s_version }}/deb/Release.key | \
    gpg --dearmor -o /etc/apt/keyrings/kubernetes-{{ k8s_version }}.gpg
  args:
    creates: /etc/apt/keyrings/kubernetes-{{ k8s_version }}.gpg

- name: Add K8s repository
  copy:
    dest: /etc/apt/sources.list.d/kubernetes-{{ k8s_version }}.list
    content: "deb [signed-by=/etc/apt/keyrings/kubernetes-{{ k8s_version }}.gpg] https://pkgs.k8s.io/core:/stable:/v{{ k8s_version }}/deb/ /"

- name: Update apt cache
  apt:
    update_cache: yes

- name: Install Kubernetes packages
  apt:
    name:
      - kubeadm=1.30.*
      - kubelet=1.30.*
      - kubectl=1.30.*
    state: present

- name: Hold Kubernetes packages
  dpkg_selections:
    name: "{{ item }}"
    selection: hold
  loop:
    - kubeadm
    - kubelet
    - kubectl
```

# 📄 roles/kubernetes/handlers/main.yml

```yaml
---
# Currently no handlers needed here
```

---

# 📄 roles/cni/tasks/main.yml

```yaml
---
- name: Apply Flannel CNI
  shell: kubectl apply -f {{ flannel_manifest }}
  args:
    creates: /tmp/flannel-applied
  register: flannel_apply
  changed_when: flannel_apply.rc == 0
  ignore_errors: yes
```

---

# 📄 roles/join/tasks/main.yml

```yaml
---
- name: Check if worker already joined
  stat:
    path: /etc/kubernetes/kubelet.conf
  register: worker_joined

- name: Fetch join script from master
  fetch:
    src: /tmp/kubeadm_join.sh
    dest: /tmp/kubeadm_join.sh
    flat: yes
  delegate_to: "{{ groups['masters'][0] }}"
  run_once: true

- name: Copy join script to worker
  copy:
    src: /tmp/kubeadm_join.sh
    dest: /tmp/kubeadm_join.sh
    mode: 0755
  when: not worker_joined.stat.exists

- name: Run kubeadm join
  command: sh /tmp/kubeadm_join.sh
  when: not worker_joined.stat.exists
```

---

# 📄 playbooks/cluster-setup.yml

```yaml
---
- name: Kubernetes Cluster Setup
  hosts: all
  become: yes
  vars_files:
    - ../group_vars/all.yml

  pre_tasks:
    - name: Update and upgrade system
      apt:
        update_cache: yes
        upgrade: dist

    - name: Install prerequisites
      apt:
        name:
          - apt-transport-https
          - ca-certificates
          - curl
          - gnupg
          - lsb-release
        state: present

    - name: Disable swap
      shell: swapoff -a
      ignore_errors: yes

    - name: Remove swap from fstab
      lineinfile:
        path: /etc/fstab
        regexp: '^.*swap.*$'
        state: absent

    - name: Load kernel modules
      shell: |
        cat <<EOF | tee /etc/modules-load.d/k8s.conf
        overlay
        br_netfilter
        EOF
        modprobe overlay
        modprobe br_netfilter

    - name: Set sysctl params
      copy:
        dest: /etc/sysctl.d/k8s.conf
        content: |
          net.bridge.bridge-nf-call-iptables  = 1
          net.bridge.bridge-nf-call-ip6tables = 1
          net.ipv4.ip_forward                 = 1
      notify: apply sysctl

    - name: Apply sysctl immediately
      shell: sysctl --system

  roles:
    - containerd
    - kubernetes

- name: Initialize Kubernetes master and deploy CNI
  hosts: masters
  become: yes
  vars_files:
    - ../group_vars/all.yml
  tasks:
    - name: Check if master is already initialized
      stat:
        path: /etc/kubernetes/admin.conf
      register: k8s_master_init

    - name: kubeadm init
      command: >
        kubeadm init
        --pod-network-cidr={{ pod_network_cidr }}
        --ignore-preflight-errors=all
      when: not k8s_master_init.stat.exists
      register: kubeadm_output

    - name: Create kube config directory
      file:
        path: /home/ubuntu/.kube
        state: directory
        owner: ubuntu
        group: ubuntu
        mode: 0755

    - name: Copy admin.conf to user kube config
      copy:
        src: /etc/kubernetes/admin.conf
        dest: /home/ubuntu/.kube/config
        remote_src: yes
        owner: ubuntu
        group: ubuntu
        mode: 0644

    - name: Deploy Flannel CNI
      include_role:
        name: cni

    - name: Save kubeadm join command
      command: kubeadm token create --print-join-command
      register: join_cmd

    - name: Write join command to file
      copy:
        content: "{{ join_cmd.stdout }}"
        dest: /tmp/kubeadm_join.sh
        mode: 0755

- name: Join worker nodes to cluster
  hosts: workers
  become: yes
  roles:
    - join

  handlers:
    - name: apply sysctl
      shell: sysctl --system

    - name: restart containerd
      systemd:
        name: containerd
        state: restarted
```

---

# ✅ Benefits of this Modular Setup

1. **Reusability** – Each role can be used in other clusters.
2. **Idempotence** – Tasks are checked before execution.
3. **Clean separation** – `containerd`, `kubernetes`, `CNI`, `join`.
4. **Easily extendable** – Add roles for monitoring, ingress, metrics, etc.

---

If you want, I can also **add automatic handling for HA masters and multiple CNIs (Calico, Flannel, etc.)**, so you can just switch CNI by a variable without touching the playbooks.

Do you want me to add that?
