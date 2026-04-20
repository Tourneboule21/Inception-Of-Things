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

