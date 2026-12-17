#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export IPHONEOS_DEPLOYMENT_TARGET=16.0
export CARGO_TARGET_DIR="$PWD/build/rust"
rustup target add aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios
for target in aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios; do
 cargo build --manifest-path engine/Cargo.toml --release --target "$target"
done
mkdir -p build/headers build/universal-sim Frameworks
lipo -create build/rust/aarch64-apple-ios-sim/release/libvoxel_engine.a build/rust/x86_64-apple-ios/release/libvoxel_engine.a -output build/universal-sim/libvoxel_engine.a
cp ios-launcher/EngineBridge.h build/headers/
rm -rf Frameworks/VoxelEngine.xcframework
xcodebuild -create-xcframework -library build/rust/aarch64-apple-ios/release/libvoxel_engine.a -headers build/headers -library build/universal-sim/libvoxel_engine.a -headers build/headers -output Frameworks/VoxelEngine.xcframework
