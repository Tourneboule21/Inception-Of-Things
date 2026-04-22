#!/bin/env bash

kubectl apply -f config/
until kubectl api-resources | grep IngressRouteTCP &> /dev/null; do
  sleep 2
done
kubectl apply -f traefik-config.yaml
