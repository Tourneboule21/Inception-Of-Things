#!/bin/bash

source utils.sh

info_message "creating namespaces ['argocd', 'dev']\n"
kubectl create namespace argocd
kubectl create namespace dev

info_message "installing argocd...\n"
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

info_message "applying configs...\n"
kubectl apply -f $HOME/IoT/p3/config/ingress.yaml
kubectl apply -f $HOME/IoT/p3/config/argocd.yaml

info_message "waiting for argocd pods to start...\n"
kubectl wait --for=condition=Ready pods --all -n argocd --timeout=1042s

argocd_password=$(argocd admin initial-password -n argocd | head -n 1)

log_info "ARGOCD" "admin" $argocd_password
