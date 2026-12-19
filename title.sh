#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p checks
npx remotion render src/index.ts Afterglow checks/afterglow.mp4 --codec=h264 --crf=12 --image-format=png --concurrency=4 --color-space=bt709 --overwrite --log=warn
