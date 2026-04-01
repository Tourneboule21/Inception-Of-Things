#!/bin/bash

wget https://github.com/argoproj/argo-cd/releases/download/v3.3.6/argocd-linux-amd64

chmod +x argocd-linux-amd64
sudo mv argocd-linux-amd64 /usr/local/bin/argocd
