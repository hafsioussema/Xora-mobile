#!/bin/bash
# Run this script to generate the local JS bundle for HashConnect and Hedera SDK
echo "Installing dependencies..."
npm init -y > /dev/null 2>&1
npm install hashconnect@3.0.14 @hashgraph/sdk@2.81.0

echo "Bundling..."
npx -y esbuild entry.js --bundle --minify --outfile=bundle.js

echo "Bundle generated at assets/web/bundle.js"
