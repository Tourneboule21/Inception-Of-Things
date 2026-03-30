#!/bin/bash

ARGO_PASS=$(argocd admin initial-password -n argocd | sed -n 1,1p)

argocd login argocd.com --username admin --password $ARGO_PASS --insecure
argocd app create iot-p3-cargo --repo https://github.com/Tourneboule21/test-app --path test-app --dest-namespace dev --dest-server https://kubernetes.default.svc
argocd app sync iot-p3

printf "argocd login: admin:$ARGO_PASS\n"
