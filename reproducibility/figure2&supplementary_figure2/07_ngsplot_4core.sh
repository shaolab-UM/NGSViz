#!/usr/bin/env bash
set -euo pipefail
bash "$(dirname "$0")/01_run.sh" ngsplot 4 "$@"
