#!/bin/env bash

kubectl apply -f config/
until kubectl get crd ingressroutetcps.traefik.io &> /dev/null; do
  sleep 5
done
kubectl apply -f traefik-config.yaml
