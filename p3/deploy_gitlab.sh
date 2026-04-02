#!/bin/bash

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update gitlab

helm install -n gitlab gitlab gitlab/gitlab -f helm_config.yaml
kubectl apply -f ssh_config.yaml

printf "Wait for gitlab pods to be ready...\n"
kubectl wait --for=condition=Ready -n gitlab pod --all --timeout=-1s
printf "All pods should be ready...\n"

printf "Creating test repository\n"
