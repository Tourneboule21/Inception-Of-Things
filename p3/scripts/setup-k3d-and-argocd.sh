#!/bin/bash

print_blue() {
	printf "\e[38;2;39;132;245m$@\e[0m"
}

info_message() {
	print_blue "[INFO] "
	printf "$@"
}

log_info() {
	print_blue "----[ $1 ]----\n"
	print_blue "Login: "
	echo $2
	print_blue "Password: "
	echo $3
	if [[ $4 != '' ]];then
		echo $4
	fi
	print_blue "------------\n"
}

info_message "deleting old k3d cluster...\n"
k3d cluster delete

info_message "creating new k3d cluster...\n"
k3d cluster create --k3s-arg="--disable=traefik@server:0"

info_message "creating namespaces ['argocd', 'dev']\n"
kubectl create namespace argocd
kubectl create namespace dev

info_message "installing argocd...\n"
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

info_message "applying configs...\n"
kubectl apply -f $HOME/IoT/p3/config/ingress.yaml
kubectl apply -f $HOME/IoT/p3/config/argocd.yaml

info_message "waiting for argocd pods to start...\n"
kubectl wait --for=condition=Ready pods --all -n argocd --timeout=1042s

password=$(argocd admin initial-password -n argocd | head -n 1)
info_message "argocd admin password: $password\n"

#gitlab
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

helm install gitlab gitlab/gitlab -n gitlab --values $HOME/IoT/p3/config/gitlab_values.yaml

gitlab_password=$(kubectl get secret -n gitlab gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)

log_info "GITLAB" "root" $gitlab_password

