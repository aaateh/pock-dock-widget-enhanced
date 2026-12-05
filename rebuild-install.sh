#!/bin/zsh
# Rebuild the Dock widget executable from these sources and install it into
# the ALREADY INSTALLED Dock.pock bundle — only Contents/MacOS/Dock is
# replaced, everything else in the bundle stays untouched.
#
# Requirements: macOS with Touch Bar, Pock installed (the Dock.pock bundle
# provides the runtime PockKit/TinyConstraints frameworks), Xcode Command
# Line Tools, git (to fetch upstream module sources, both MIT).
#
# Compile only, without touching Pock:  NO_INSTALL=1 ./rebuild-install.sh

set -e
cd "$(dirname "$0")"

POCK_WIDGETS="$HOME/Library/Application Support/Pock/Widgets"
FW_SRC="$POCK_WIDGETS/Dock.pock/Contents/Frameworks"
INSTALLED="$POCK_WIDGETS/Dock.pock"
TARGET="x86_64-apple-macos11.0"
mkdir -p objs build

echo "== 1. import modules from upstream sources (compile-time only) =="
# The runtime frameworks already live inside the installed Dock.pock; here we
# only need importable Swift modules. Both upstream projects are MIT.
if [ ! -d build/TinyConstraints.framework/Modules ]; then
  rm -rf objs/TinyConstraints-src
  git clone --depth 1 https://github.com/roberthein/TinyConstraints.git objs/TinyConstraints-src
  mkdir -p build/TinyConstraints.framework/Modules/TinyConstraints.swiftmodule
  swiftc -swift-version 5 -target "$TARGET" -module-name TinyConstraints \
    -parse-as-library -emit-module \
    -emit-module-path build/TinyConstraints.framework/Modules/TinyConstraints.swiftmodule/x86_64.swiftmodule \
    $(find objs/TinyConstraints-src/TinyConstraints -name '*.swift') \
    || { echo "TINYCONSTRAINTS MODULE FAILED"; exit 1; }
fi
if [ ! -d build/PockKit.framework/Modules ]; then
  rm -rf objs/PockKit-src
  git clone --depth 1 https://github.com/pock/pockkit.git objs/PockKit-src
  mkdir -p build/PockKit.framework/Modules/PockKit.swiftmodule
  swiftc -swift-version 5 -target "$TARGET" -module-name PockKit \
    -parse-as-library -emit-module -F build \
    -emit-module-path build/PockKit.framework/Modules/PockKit.swiftmodule/x86_64.swiftmodule \
    $(find objs/PockKit-src/PockKit -name '*.swift') \
    || { echo "POCKKIT MODULE FAILED"; exit 1; }
fi

echo "== 2. compile ObjC helper =="
clang -c -fobjc-arc -target "$TARGET" Dock/Sources/Helpers/PockDockHelper/PockDockHelper.m -o objs/PockDockHelper.o

echo "== 3. compile Swift =="
find Dock/Sources -name '*.swift' | sort > objs/sources.txt
swiftc -swift-version 5 -target "$TARGET" -module-name Dock -parse-as-library \
  -whole-module-optimization \
  -import-objc-header Dock/Sources/Bridging-Header.h \
  -F build -framework PockKit -framework TinyConstraints \
  -emit-object -o objs/Dock.o @objs/sources.txt \
  || { echo "COMPILE FAILED"; exit 1; }

echo "== 4. link =="
if swiftc -target "$TARGET" -o build/Dock objs/Dock.o objs/PockDockHelper.o \
     "$FW_SRC/PockKit.framework/Versions/A/PockKit" "$FW_SRC/TinyConstraints.framework/Versions/A/TinyConstraints" \
     -Xlinker -bundle -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" 2> build/link.log; then
  grep -vE "auto-linked" build/link.log | head -5 || true
else
  head -20 build/link.log
  echo "LINK FAILED"; exit 1
fi
echo "built: build/Dock ($(du -h build/Dock | cut -f1 | tr -d ' '))"

if [ "${NO_INSTALL:-0}" = "1" ]; then
  echo "NO_INSTALL=1 — stopping here (nothing was installed)"
  exit 0
fi

echo "== 5. install ONLY the executable into the installed Dock.pock =="
[ -d "$INSTALLED" ] || { echo "Dock.pock not found at: $INSTALLED (install Pock first)"; exit 1; }
pkill -x Pock 2>/dev/null || true
sleep 2
cp build/Dock "$INSTALLED/Contents/MacOS/Dock"
codesign --force -s - "$INSTALLED" 2>/dev/null
echo "installed: $INSTALLED/Contents/MacOS/Dock"

echo "== 6. start Pock =="
open -a Pock
sleep 6
pgrep -lx Pock >/dev/null && echo "POCK RUNNING" || echo "WARNING: Pock is not running (check manually: open -a Pock)"
