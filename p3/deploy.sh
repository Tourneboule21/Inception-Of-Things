#!/bin/bash

k3d cluster create iot-p3

kubectl create namespace dev
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl apply -f ./argocd_conf.yaml
kubectl wait --for=condition=Ready -n argocd pod --all --timeout=-1s

argocd admin initial-password -n argocd

./setup.sh
