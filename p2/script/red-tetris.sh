#!/bin/bash

sleep 10
kubectl apply -f pods/red-tetris.yaml
kubectl apply -f svc.yaml
kubectl apply -f ingress.yaml
