#!/bin/bash

source utils.sh

config_path="$HOME/IoT/bonus/config"

info_message "creating namespace 'gitlab'\n"
kubectl create namespace gitlab

info_message "checking if helm is installed...\n"

which helm 2>&1>/dev/null
if [[ $? != 0 ]]; then
	info_message "helm is not installed\n"
	info_message "downloading helm...\n"
	curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4
	chmod 700 get_helm.sh

	info_message "installing helm...\n"
	./get_helm.sh
else
	info_message "helm is already installed\n"
fi

info_message "installing gitlab...\n"

helm repo add gitlab https://charts.gitlab.io/

helm install gitlab gitlab/gitlab -n gitlab --values $config_path/gitlab_values.yaml

gitlab_password=$(kubectl get secret -n gitlab gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)

info_message "setting up https...\n"
kubectl apply -f $config_path/issuer.yaml

info_message "setting up ssh...\n"
kubectl apply -f $config_path/ssh_config.yaml

info_message "setting up dns...\n"
kubectl apply -f $config_path/coredns.yaml

log_info "GITLAB" "root" $gitlab_password

