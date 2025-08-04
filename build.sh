#!/bin/bash
set -euo pipefail
SCRIPT_DIR=$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )
WINDOWS_PATH="${SCRIPT_DIR}/hyperVWindowsServer2025"
IMAGE="hyperVWindowsServer2025.pkr.hcl"


pushd "${WINDOWS_PATH}"
packer init "${WINDOWS_PATH}/${IMAGE}"
packer fmt "${WINDOWS_PATH}/${IMAGE}"
packer validate "${WINDOWS_PATH}/${IMAGE}"
packer build -force "${WINDOWS_PATH}/${IMAGE}"
popd
