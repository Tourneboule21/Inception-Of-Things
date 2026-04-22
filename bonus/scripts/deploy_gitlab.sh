#!/bin/env bash

pushd $(dirname "${BASH_SOURCE[0]}") 2>&1>/dev/null
source utils.sh

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update

info_message "Installing gitlab..."
helm install --version 9.11.0 -n gitlab gitlab gitlab/gitlab --values ../config/gitlab-config.yaml

info_message "Applying ssh-config...\n"
kubectl apply -f ../config/ssh-config.yaml

info_message "Add gitlab hostname to coredns...\n"
kubectl apply -f ../config/coredns-update.yaml

gitlab_password=$(kubectl -n gitlab get secret gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)

log_info "GITLAB" "root" $gitlab_password

popd 2>&1>/dev/null
