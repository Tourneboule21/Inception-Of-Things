#!/bin/bash

kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io
helm repo update gitlab

helm install -n gitlab gitlab gitlab/gitlab -f helm_config.yaml
