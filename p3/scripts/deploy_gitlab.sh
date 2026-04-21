#!/bin/bash

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update gitlab

helm install -n gitlab gitlab gitlab/gitlab -f ../config/gitlab-config.yaml
kubectl apply -f ../config/ssh-config.yaml
kubectl apply -f ../config/issuer.yaml

printf "Wait for gitlab pods to be ready...\n"
kubectl wait --for=condition=Ready -n gitlab pod --all --timeout=-1s
