#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Setarea ceruta de enunt este TRUE implicit in headers.clp.
# Scriptul o seteaza si explicit dupa fiecare reset.
python3 run_tests.py "${1:-fz_clips}" --measure
