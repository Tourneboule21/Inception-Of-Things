#!/bin/env bash

CLUSTER_NAME=${1:-iot-p3}
APP_NAME="test-app"
CLUSTER_ALREADY_EXIST=0

pushd $(dirname "${BASH_SOURCE[0]}") 2>&1>/dev/null
source ./utils.sh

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
		./install_deps.sh $missing_dep
	fi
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
	fi
}

info_message "Checking for dependencies...\n"
check_dependencies

check_groups

check_cluster
if [ ${CLUSTER_ALREADY_EXIST} -eq 1 ]; then
	info_message "Delete ${CLUSTER_NAME} cluster...\n"
	k3d cluster delete ${CLUSTER_NAME}
fi

info_message "Create new ${CLUSTER_NAME} cluster...\n"
k3d cluster create ${CLUSTER_NAME}

kubectl create namespace dev
kubectl create namespace argocd

info_message "Installing argocd...\n"
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
if [[ $? != 0 ]]; then
	error_message "Failed to install argocd\n"
	popd 2>&1>/dev/null
	exit $?
fi

kubectl apply -f ../config/argocd-config.yaml

info_message "Waiting for argocd to start...\n"
kubectl wait --for=condition=Ready -n argocd pod --all --timeout=-1s

info_message "Setting argocd env variables...\n"

ARGO_CD_SET_PASSWORD=$(argocd admin initial-password -n argocd)
ARGO_CD_DEFAULT_PASSWORD=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f1)
ARGO_CD_DEFAULT_PASSWORD_MSG=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f2-)

info_message "Logging into argocd...\n"
argocd login argocd.com --username admin --password $ARGO_CD_DEFAULT_PASSWORD --insecure --grpc-web

info_message "Creating argocd app...\n"
iteration=0
fail="false"
until argocd app create $APP_NAME --repo https://github.com/Tourneboule21/lcrimet-ception --path test-app --dest-namespace dev --dest-server https://kubernetes.default.svc --sync-policy automated --grpc-web 2>&1>/dev/null; do
	printf "Iteration: ${iteration}\n"
	if [ $iteration -gt 4 ]; then
		fail="true"
		break
	fi
	error_message "Failed to create ${APP_NAME}\n"
	printf "Retrying..."
	iteration=$((iteration+1))
done

if [[ $fail == "true" ]]; then
	warning_message "Failed to create ${APP_NAME}, add it manually\n"
else
	info_message "${APP_NAME} created successfully\n"
fi

log_info "ARGOCD" "admin" $ARGO_CD_DEFAULT_PASSWORD "${ARGO_CD_DEFAULT_PASSWORD_MSG}"

popd 2>&1>/dev/null
