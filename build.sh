#!/bin/bash
set -e
cd "$(dirname "$0")"
OUTPUT="latte-revival.plasmoid"
rm -f "$OUTPUT"
cd package
zip -r "../$OUTPUT" .
cd ..
echo "Built $OUTPUT"
