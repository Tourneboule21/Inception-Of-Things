#!/bin/bash

source utils.sh

info_message "deleting old k3d cluster...\n"
k3d cluster delete

info_message "creating new k3d cluster...\n"
k3d cluster create
