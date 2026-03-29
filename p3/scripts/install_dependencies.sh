#!/bin/bash

docker_install() {
	# Add Docker's official GPG key:
	apt update
	apt install ca-certificates curl
	install -m 0755 -d /etc/apt/keyrings
	curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
	chmod a+r /etc/apt/keyrings/docker.asc

	# Add the repository to Apt sources:
	printf "Types: deb\nURIs: https://download.docker.com/linux/debian\nSuites: $(. /etc/os-release && echo "$VERSION_CODENAME")\nComponents: stable\nSigned-By: /etc/apt/keyrings/docker.asc\n" | tee /etc/apt/sources.list.d/docker.sources
	
	apt update
	apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

	printf "Docker installed. If you want to run docker without root, add yourself to the docker group.\n"
}

kubectl_install() {
	curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
	install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
	rm kubectl

	printf "Kubectl installed.\n"
}

k3d_install() {
	curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
	printf "K3d installed.\n"
}

helm_install() {
	curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4 | bash
	printf "Helm installed.\n"
}

argocd_install() {
	curl -LO "https://github.com/argoproj/argo-cd/releases/download/v3.3.6/argocd-linux-amd64"
	install -o root -g root -m 0755 argocd-linux-amd64 /usr/local/bin/argocd
	rm argocd-linux-amd64

	printf "ArgoCD installed.\n"
}

if [[ $(id -u) != 0 ]]; then
	printf "This script need to be run as root\n"
	sudo $0 $@
	exit 0
fi

IFS=':'
for dep in $1; do
	printf "Installing $dep\n"
	${dep}_install
done
