#!/usr/bin/env bash

set -e
source /opt/intel/oneapi/setvars.sh --force >/dev/null
exec "$@"
