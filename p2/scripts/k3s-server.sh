#!/bin/env bash

curl -sfL "https://get.k3s.io" | sh -s - \
	server \
	--node-ip #{env['SERVER_IP']} \
	--token #{env['TOKEN']} \
	--write-kubeconfig-mode 644

