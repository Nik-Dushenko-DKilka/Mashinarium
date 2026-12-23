#!/bin/bash
# Run once after cloning: turns on the checks before every commit and push.
cd "$(dirname "$0")/.." || exit 1
git config core.hooksPath .githooks && echo "Checks before commit and push are on"
