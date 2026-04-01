#!/bin/bash

curl -sfL https://get.k3s.io | sh -s - \
	--node-ip $SERVER_IP \
	--write-kubeconfig-mode 644
