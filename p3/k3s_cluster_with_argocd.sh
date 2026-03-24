#!/bin/bash

CLUSTER_NAME=${1:-iot-p3}
ARGO_CD_ARGS=${2:-argocd-cmd-params.yaml}
CLUSTER_ALREADY_EXIST=0

function cancel() {
	printf "Cancel...\n"
	exit 0
}

function check_cluster() {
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
k3d cluster create -p "80:80@loadbalancer" -p "22:22@loadbalancer" -p "443:443@loadbalancer" ${CLUSTER_NAME}
#--k3s-arg "--disable=traefik@server:0"

kubectl create namespace dev
kubectl create namespace argocd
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
printf "\e[38;2;39;132;245mLogin:\e[0m admin\n\e[38;2;39;132;245mPassword:\e[0m ${ARGO_CD_DEFAULT_PASSWORD}\n${ARGO_CD_DEFAULT_PASSWORD_MSG}\n"

kubectl apply -f argo-ingress.yaml
# kubectl port-forward svc/argocd-server 8082:80 2>&1 > /dev/null &
