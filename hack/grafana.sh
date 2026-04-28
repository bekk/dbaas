#!/usr/bin/env bash
echo "Creds is: admin/bekk"
kubectl --context=bekk-pe-dbaas port-forward svc/kube-prometheus-stack-grafana -nmonitoring 8080:80
