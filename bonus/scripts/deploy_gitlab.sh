#!/bin/env bash

source utils.sh

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update

helm install -n gitlab gitlab gitlab/gitlab --values ../config/gitlab-config.yaml

info_message "Applying ssh-config...\n"
kubectl apply -f ../config/ssh-config.yaml

info_message "Setting up https...\n"
kubectl apply -f ../config/issuer.yaml

gitlab_password = $(kubectl -n gitlab get secret gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)

log_info "GITLAB" "root" $gitlab_password
