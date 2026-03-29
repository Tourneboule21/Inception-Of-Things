#!/bin/bash

CLUSTER_NAME=${1:-iot-p3}
ARGO_CD_ARGS=../config/argocd-cmd-params.yaml
CLUSTER_ALREADY_EXIST=0

info_message() {
	printf "\e[38;2;39;132;245m[INFO]\e[0m $@"
}

warning_message() {
	printf "\e[38;2;245;214;39m[WARNING]\e[0m $@"
}

error_message() {
	printf "\e[38;2;245;39;39m[ERROR]\e[0m $@"
}

cancel() {
	printf "Cancel...\n"
	popd 2>&1>/dev/null
	exit 0
}

check_cluster() {
	local confirm=""

	if [[ $(k3d cluster list --no-headers | grep ${CLUSTER_NAME}) != "" ]]; then
		warning_message "Cluster ${CLUSTER_NAME} already exist.\n" 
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

check_groups() {
	if [[ $(groups) != *"docker"* && $(id -u) != 0 ]]; then
		error_message "You are not in the docker group. Add yourself to the docker group before using k3d\n"
		exit 1
	fi
}

check_dependencies() {

	local missing_dep=""
	local dep_list="docker:kubectl:k3d:helm:argocd"

	local IFS=':'
	for dep in $dep_list; do
		dep_path=$(which ${dep} 2>&1>/dev/null)
		if [[ $? != 0 ]]; then
			echo $dep Fail
			if [[ $missing_dep == "" ]]; then
				missing_dep=$dep
			else
				missing_dep=${missing_dep}:${dep}
			fi
		else
			echo $dep Ok
		fi
	done

	unset IFS
	if [[ ${missing_dep} != "" ]]; then
		./install_dependencies.sh $missing_dep
	fi
}

display_login() {
	printf "\e[38;2;39;132;245m--- ${1} ---\nLogin:\e[0m ${2}\n\e[38;2;39;132;245mPassword:\e[0m ${3}\n"
	if [[ ${4} ]]; then
		printf "${4}\n"
	fi
	printf "\e[38;2;39;132;245m--------------\e[0m\n"
}

pushd $(dirname "${BASH_SOURCE[0]}") 2>&1>/dev/null

info_message "Checking for dependencies...\n"
check_dependencies

helm repo add gitlab https://charts.gitlab.io

check_groups

check_cluster

if [ ${CLUSTER_ALREADY_EXIST} -eq 1 ]; then
	# printf "\e[38;2;39;132;245mDelete ${CLUSTER_NAME} cluster...\e[0m\n"
	info_message "Delete ${CLUSTER_NAME} cluster...\n"
	k3d cluster delete ${CLUSTER_NAME}
fi

info_message "Create new ${CLUSTER_NAME} cluster...\n"
k3d cluster create ${CLUSTER_NAME}

kubectl create ns dev
kubectl create ns argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
if [[ $? != 0 ]]; then
	error_message "Failed to install agrocd\n"
	popd 2>&1>/dev/null
	exit $?
fi
kubectl config set-context --current --namespace=argocd

info_message "Patch the argo cd config with ${ARGO_CD_ARGS}\n"
kubectl apply -f ${ARGO_CD_ARGS}

info_message "Wait for every pods to be ready...\n"
kubectl wait --for=condition=Ready pods --all --timeout=-1s
info_message "ArgoCD is up\n"

ARGO_CD_SET_PASSWORD=$(argocd admin initial-password -n argocd)
ARGO_CD_DEFAULT_PASSWORD=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f1)
ARGO_CD_DEFAULT_PASSWORD_MSG=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f2-)

kubectl apply -f ../config/argo-ingress.yaml

# Install GitLab with HelmChart

info_message "Installing gitlab...\n"
kubectl create ns gitlab
kubectl config set-context --current --namespace=gitlab

helm install gitlab gitlab/gitlab -f ../config/gitlab-config.yaml

# Add listen to ssh port in traefik and create ingress route for gitlab-shell
kubectl apply -f ../config/ssh-config.yaml

# Add gitlab.giot.com hostname in coredns Corefile hosts plugin
kubectl apply -f ../config/corefile-update.yaml

# Display info for ArgoCD and GitLab
display_login ArgoCD admin ${ARGO_CD_DEFAULT_PASSWORD} "${ARGO_CD_DEFAULT_PASSWORD_MSG}"
display_login GitLab root $(kubectl get secret gitlab-gitlab-initial-root-password -ojsonpath='{.data.password}' | base64 --decode ; echo)
popd 2>&1>/dev/null
