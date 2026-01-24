cat <<EOF | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: nfs-csi
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"  # DEFAULT!
provisioner: nfs.csi.k8s.io
parameters:
  server: 10.0.1.10         # YOUR NFS SERVER IP
  share: /mnt/nfs-share          # YOUR NFS EXPORT PATH
reclaimPolicy: Delete
volumeBindingMode: Immediate
EOF
