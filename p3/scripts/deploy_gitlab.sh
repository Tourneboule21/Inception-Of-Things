#!/bin/env bash

source utils.sh

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update gitlab

helm install -n gitlab gitlab gitlab/gitlab -f ../config/gitlab-config.yaml
kubectl apply -f ../config/ssh-config.yaml
kubectl apply -f ../config/issuer.yaml

printf "Wait for gitlab pods to be ready...\n"
kubectl wait --for=condition=Ready -n gitlab pod --all --timeout=-1s

gitlab_password = $(kubectl -n gitlab get secret gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)

log_info "GITLAB" "root" $gitlab_password
