#!/bin/bash
# -------------------------------------------------------
# SECRETS SETUP SCRIPT
# Git mein commit mat karo - sirf locally chalao
# -------------------------------------------------------
# Ye script sensitive secrets ko directly cluster par apply karta hai
# Production mein Sealed Secrets ya HashiCorp Vault use karo
# -------------------------------------------------------

set -euo pipefail

NAMESPACE="managed-cluster-dev"
CLUSTER_NAME="managed-cluster-dev"

echo "==> Creating namespace..."
oc create namespace $NAMESPACE --dry-run=client -o yaml | oc apply -f -

# ----------------------------
# 1. AWS Credentials
# ----------------------------
echo "==> Creating AWS credentials secret..."
oc create secret generic aws-creds-dev \
  --namespace=$NAMESPACE \
  --from-literal=aws_access_key_id="${AWS_ACCESS_KEY_ID}" \
  --from-literal=aws_secret_access_key="${AWS_SECRET_ACCESS_KEY}" \
  --dry-run=client -o yaml | oc apply -f -

# ----------------------------
# 2. Pull Secret (Hub se copy karo)
# ----------------------------
echo "==> Copying pull secret from Hub..."
oc get secret pull-secret \
  -n openshift-config \
  -o jsonpath='{.data.\.dockerconfigjson}' \
  | base64 -d > /tmp/pull-secret.json

oc create secret generic managed-cluster-dev-pull-secret \
  --namespace=$NAMESPACE \
  --from-file=.dockerconfigjson=/tmp/pull-secret.json \
  --type=kubernetes.io/dockerconfigjson \
  --dry-run=client -o yaml | oc apply -f -

rm -f /tmp/pull-secret.json

# ----------------------------
# 3. SSH Key
# ----------------------------
echo "==> Creating SSH key pair..."
if [ ! -f ~/.ssh/${CLUSTER_NAME}_rsa ]; then
  ssh-keygen -t rsa -b 4096 \
    -f ~/.ssh/${CLUSTER_NAME}_rsa \
    -N "" \
    -C "cluster-install-key"
  echo "SSH key generated at ~/.ssh/${CLUSTER_NAME}_rsa"
else
  echo "SSH key already exists, using existing key"
fi

oc create secret generic managed-cluster-dev-ssh-key \
  --namespace=$NAMESPACE \
  --from-file=ssh-privatekey=~/.ssh/${CLUSTER_NAME}_rsa \
  --from-file=ssh-publickey=~/.ssh/${CLUSTER_NAME}_rsa.pub \
  --dry-run=client -o yaml | oc apply -f -

echo ""
echo "✅ All secrets created in namespace: $NAMESPACE"
echo ""
echo "Next steps:"
echo "  1. Git mein clusters/managed-cluster-dev/ push karo"
echo "  2. ArgoCD ApplicationSet automatically cluster deploy karega"
echo "  3. Progress dekho:"
echo "     watch oc get clusterdeployment -n $NAMESPACE -o wide"
