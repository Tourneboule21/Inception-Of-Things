#!/bin/bash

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

info_message "Checking for dependencies...\n"
check_dependencies

CLUSTER_EXIST=$(k3d cluster list | sed -n 2,2p | awk {'printf $1'})

if [ "$CLUSTER_EXIST" = "iot-p3" ] ; then
	info_message "Cluster already exist\n"
	k3d cluster delete iot-p3
else
	k3d cluster create iot-p3 -p "2222:22@loadbalancer"
fi

info_message "creating 'dev' & 'argocd' namespaces'\n"
kubectl create namespace dev
kubectl create namespace argocd

info_message "Installing argocd\n"
wget https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl apply -n argocd --server-side --force-conflicts -f install.yaml
rm install.yaml

kubectl apply -f ../config/argocd-config.yaml

info_message "Waiting for argocd to start...\n"
kubectl wait --for=condition=Ready -n argocd pod --all --timeout=-1s

info_message "Setting argocd env variables...\n"
ARGO_NAME=iot-p3

ARGO_CD_SET_PASSWORD=$(argocd admin initial-password -n argocd)
ARGO_CD_DEFAULT_PASSWORD=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f1)
ARGO_CD_DEFAULT_PASSWORD_MSG=$(echo ${ARGO_CD_SET_PASSWORD} | cut -d' ' -f2-)

info_message "Loging in to argocd...\n"
argocd login argocd.com --username admin --password $ARGO_CD_DEFAULT_PASSWORD --insecure

info_message "Creating argocd app...\n"
argocd app create $ARGO_NAME --repo https://github.com/Tourneboule21/test-app --path test-app --dest-namespace dev --dest-server https://kubernetes.default.svc
argocd app sync $ARGO_NAME

log_info "ARGOCD" "admin" $ARGO_CD_DEFAULT_PASSWORD $ARGO_CD_DEFAULT_PASSWORD_MSG

./deploy_gitlab.sh
