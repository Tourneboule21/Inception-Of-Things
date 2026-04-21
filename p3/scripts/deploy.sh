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

printf "Checking for dependencies...\n"
check_dependencies

CLUSTER_EXIST=$(k3d cluster list | sed -n 2,2p | awk {'printf $1'})

if [ "$CLUSTER_EXIST" = "iot-p3" ] ; then
	printf "Cluster already exist\n"
	k3d cluster delete iot-p3
else
	k3d cluster create iot-p3 -p "2222:22@loadbalancer"
fi

kubectl create namespace dev
kubectl create namespace argocd
wget https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl apply -n argocd --server-side --force-conflicts -f install.yaml
rm install.yaml
kubectl apply -f ../config/argocd-config.yaml

kubectl wait --for=condition=Ready -n argocd pod --all --timeout=-1s

ARGO_PASS=$(argocd admin initial-password -n argocd | sed -n 1,1p)
ARGO_NAME=iot-p3

argocd login argocd.com --username admin --password $ARGO_PASS --insecure
argocd app create $ARGO_NAME --repo https://github.com/Tourneboule21/test-app --path test-app --dest-namespace dev --dest-server https://kubernetes.default.svc
argocd app sync $ARGO_NAME

printf "login admin:$ARGO_PASS\n"

./deploy_gitlab.sh
