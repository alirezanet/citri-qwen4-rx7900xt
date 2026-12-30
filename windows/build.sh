#!/usr/bin/env bash
# Run inside an MSYS2 UCRT64 shell, from a checkout including submodules.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ${MSYSTEM:-} == UCRT64 ]] || { echo 'Use MSYS2 UCRT64' >&2; exit 1; }
core=${CITRI_CORE:-../citri}
[[ -f $core/lib/citri/server.rb ]] || { echo 'Set CITRI_CORE to the Citri core checkout' >&2; exit 1; }
[[ -f deps/llama.cpp/CMakeLists.txt && $(wc -c < deps/qwen4-langfix/langfix_v4.pt) -gt 1000000 ]] || { echo 'Initialize submodules and pull Git LFS objects first' >&2; exit 1; }
export CMAKE_GENERATOR=Ninja
ruby -S rake compile
ruby windows/precision.rb
ruby -I"$core/lib" -Ilib -e 'require "citri/engine/qwen4/rx7900xtx"; abort "Missing native extension" unless defined?(Citri::Engine::Qwen4::RX7900XTX::Compute::Context); Dir["test/*_test.rb"].sort.each { |file| require_relative file }'
