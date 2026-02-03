# Ansible playbook for initial setup

## Outstanding Tasks

### Longhorn Basic Auth Setup

The ingress for the longhorn UI uses basic auth to protect access to it. This needs to be setup before you can access it.
Following are the steps to achieve a correct configuration.

1. Start by creating a htpasswd file:

```shell
$ USER="<USERNAME_HERE>"
$ PASSWORD="<PASSWORD_HERE>"
$ echo "${USER}:$(openssl passwd -stdin -apr1 <<< ${PASSWORD})" >> auth
```

2. Create the required secret on the kubernetes cluster:

```shell
kubectl -n longhorn-system create secret generic basic-auth --from-file=auth
```
