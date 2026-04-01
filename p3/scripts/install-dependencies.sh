#!/bin/bash

check_install() {
	if [[ $? == 0 ]]; then
		printf "$1 installed successfully ✅\n"
	else
		printf "error while installing $1 ❌ \n" 1>&2
	fi
}

install() {
	printf "Installing $1..."
	bash dependencies/$1-install.sh
	check_install $1
}

install docker
install k3d
install kubectl
install argo-cd-cli
