#!/bin/bash

CLUSTER_NAME=${1:-iot-p3}
ARGO_CD_ARGS=${2:-argocd-cmd-params.yaml}
CLUSTER_ALREADY_EXIST=0

cancel() {
	printf "Cancel...\n"
	exit 0
}

check_cluster() {
	local confirm=""

	if [[ $(k3d cluster list --no-headers | grep ${CLUSTER_NAME}) != "" ]]; then
		printf "\e[38;2;245;214;39mWarning:\e[0m Cluster ${CLUSTER_NAME} already exist.\n" 
		while [[ ${confirm} != "y" && ${confirm} != "Y" ]]; do
			read -s -n1 -p "Proceed anyway [y/N]: " confirm
			printf "\n"
			if [[ $(echo ${confirm} | wc -c) -le 1 || ${confirm} == "n" || ${confirm} == "N" ]]; then
				cancel
			fi
			CLUSTER_ALREADY_EXIST=1
		done
	fi
}

display_login() {
	printf "\e[38;2;39;132;245m--- ${1} ---\nLogin:\e[0m ${2}\n\e[38;2;39;132;245mPassword:\e[0m ${3}\n"
	if [[ ${4} ]]; then
		printf "${4}\n"
	fi
	printf "\e[38;2;39;132;245m--------------\e[0m\n"
}

if [[ $1 == "--help" ]]; then
	echo "${0} <cluster name> <argocd params yaml>"
	exit 0
fi

check_cluster

if [ ${CLUSTER_ALREADY_EXIST} -eq 1 ]; then
	printf "\e[38;2;39;132;245mDelete ${CLUSTER_NAME} cluster...\e[0m\n"
	k3d cluster delete ${CLUSTER_NAME}
fi
printf "\e[38;2;39;132;245mCreate new ${CLUSTER_NAME} cluster...\e[0m\n"
# k3d cluster create -p "80:80@loadbalancer" -p "22:22@loadbalancer" -p "443:443@loadbalancer" ${CLUSTER_NAME}
k3d cluster create ${CLUSTER_NAME}

kubectl create ns dev
kubectl create ns argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
if [ $? -ne 0 ]; then
	printf "\e[38;2;245;39;39Error\e[0m\n"
	exit $?
fi
kubectl config set-context --current --namespace=argocd

printf "\e[38;2;39;132;245mPatch the argo cd config with ${ARGO_CD_ARGS}\e[0m\n"
kubectl apply -f ${ARGO_CD_ARGS}

printf "\e[38;2;39;132;245mWait for every pods to be ready...\e[0m\n"
kubectl wait --for=condition=Ready pods --all --timeout=-1s
printf "\e[38;2;39;132;245mDone.\e[0m\n"

ARGO_CD_SET_PASSWORD=$(argocd admin initial-password -n argocd)
ARGO_CD_DEFAULT_PASSWORD=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f1)
ARGO_CD_DEFAULT_PASSWORD_MSG=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f2-)

kubectl apply -f argo-ingress.yaml

# Install GitLab with HelmChart

kubectl create ns gitlab
kubectl config set-context --current --namespace=gitlab

helm install gitlab gitlab/gitlab -f gitlab-config.yaml

# Add listen to ssh port in traefik
kubectl apply -f traefik-ssh-config.yaml

# Create an IngressRoute to redirect ssh to gitlab-shell
kubectl apply -f gitlab-ssh-ingressroute.yaml

# Add gitlab.giot.com hostname in coredns Corefile hosts plugin
kubectl apply -f corefile_update.yaml

# Display info for ArgoCD and GitLab
display_login ArgoCD admin ${ARGO_CD_DEFAULT_PASSWORD} "${ARGO_CD_DEFAULT_PASSWORD_MSG}"
display_login GitLab root $(kubectl get secret gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)
