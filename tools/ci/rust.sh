# Sourced by the CI steps that build Rust. firka-builder has no Rust or C compiler yet,
# so the toolchain is installed into the workspace once and shared by later steps.
export RUSTUP_HOME="$CI_WORKSPACE/.rustup"
export CARGO_HOME="$CI_WORKSPACE/.cargo-home"
export PATH="$CARGO_HOME/bin:$PATH"

if ! command -v cc >/dev/null; then
  apt-get update -qq
  apt-get install -y -qq --no-install-recommends build-essential pkg-config >/dev/null
fi

if ! command -v rustup >/dev/null; then
  curl -sSf https://sh.rustup.rs | sh -s -- -y -q --no-modify-path --profile minimal --default-toolchain 1.100.1
  rustup target add wasm32-wasip2 aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android
fi
