#!/bin/bash
set -euo pipefail

mkdir -p build
xcrun -sdk iphoneos clang++ \
  -arch arm64 \
  -miphoneos-version-min=13.0 \
  -shared -fPIC \
  -fobjc-arc \
  -framework UIKit \
  -framework Foundation \
  -framework CoreGraphics \
  -install_name "@rpath/TRBAOShareMap.dylib" \
  TRBAOShareMap.mm \
  -o build/TRBAOShareMap.dylib

codesign -f -s - build/TRBAOShareMap.dylib
echo "[OK] Built build/TRBAOShareMap.dylib"
