#!/bin/env bash

curl -sfL "https://get.k3s.io" | sh -s - \
	server \
	--node-ip $SERVER_IP \
	--token $TOKEN \
	--write-kubeconfig-mode 644

