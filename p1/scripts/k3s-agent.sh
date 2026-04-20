#!/bin/env bash

curl -sfL https://get.k3s.io | sh -s - \
	agent \
	--node-ip $AGENT_IP \
	--token $TOKEN \
	--server https://$SERVER_IP:6443
