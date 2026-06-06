# -------------------------------------------------------
# EXISTING CLUSTER ke workers ko Spot pe migrate karo
# (Agar cluster already run ho raha hai)
# -------------------------------------------------------
# Managed cluster ka kubeconfig set karo pehle:
#   export KUBECONFIG=/tmp/managed-kubeconfig
#
# Phir chalao:
#   bash spot-machineset-patch.sh
# -------------------------------------------------------

#!/bin/bash
set -euo pipefail

echo "==> Current MachineSets:"
oc get machineset -n openshift-machine-api

echo ""
echo "==> Worker MachineSets ko Spot pe patch kar raha hoon..."

# Saare worker MachineSet ke naam lo
MACHINESETS=$(oc get machineset -n openshift-machine-api \
  -o jsonpath='{.items[*].metadata.name}')

for MS in $MACHINESETS; do
  echo "Patching: $MS"
  oc patch machineset "$MS" \
    -n openshift-machine-api \
    --type=merge \
    -p '{
      "spec": {
        "template": {
          "spec": {
            "providerSpec": {
              "value": {
                "spotMarketOptions": {
                  "maxPrice": ""
                }
              }
            }
          }
        }
      }
    }'
  echo "✅ $MS patched"
done

echo ""
echo "==> NOTE: Existing machines affect nahi honge."
echo "    Naye machines (scale up ya replacement) Spot pe aayenge."
echo ""
echo "==> Force replace karne ke liye (rolling):"
echo "    oc scale machineset <name> -n openshift-machine-api --replicas=0"
echo "    oc scale machineset <name> -n openshift-machine-api --replicas=<original>"
