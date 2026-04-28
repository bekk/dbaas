#!/usr/bin/env bash
kubectl config delete-context bekk-pe-dbaas
gcloud container clusters get-credentials dbaas --region europe-north2 --project platform-engineering-25-26
kubectl config rename-context gke_platform-engineering-25-26_europe-north2_dbaas bekk-pe-dbaas
