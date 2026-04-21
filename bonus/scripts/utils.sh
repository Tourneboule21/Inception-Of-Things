print_blue() {
	printf "\e[38;2;39;132;245m$@\e[0m"
}

info_message() {
	print_blue "[INFO] "
	printf "$@"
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
