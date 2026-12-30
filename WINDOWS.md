# Citri on Windows 11 · Radeon RX 7900 XT

This branch starts at `kazuho/citri-qwen4-rx7900xtx` commit `0d22e4bf278b8663312805eb6a28eb60626629f6`, not the legacy portable Citron ABI. It adapts Windows mappings, prefetch and the arena cap from `rekaXua/citron_windows`. Use the matching engine, native extension, shaders and separate Citri core together. Never overlay this tree on a Citron installation.

## Build

Use Git for Windows with Git LFS. From the engine checkout in Git Bash:

```bash
git submodule update --init --depth 1
git -C deps/qwen4-langfix lfs pull
git clone https://github.com/kazuho/citri.git ../citri
git -C ../citri checkout --detach 295acf5fd33800c6a5705dc2417d01bf3614a16d
```

In an up-to-date MSYS2 **UCRT64** shell, from this checkout:

```bash
pacman -S --needed make unzip mingw-w64-ucrt-x86_64-{gcc,libgomp,cmake,ninja,ruby,vulkan-headers,vulkan-loader,shaderc,spirv-tools,spirv-headers}
gem install --no-document rack rackup webrick minitest-mock rake
bash windows/build.sh
```

The script uses Ninja, CMake, Ruby and GNU Make. `CITRI_CORE` overrides `../citri`. Tested with UCRT64 Ruby 4.0.10, GCC 16.2, CMake 4.5.2, Rack 3.2.9, rackup 2.3.1 and WEBrick 1.9.2. Build on the target CPU. For a fresh build remove only the generated `build` directory. The standard test run omits three optional model-dependent tests; upstream's multi-GPU-slot restore case is not supported on Windows.

## Run the API

Keep the original two numbered shards together. Use local absolute paths with forward slashes. Ensure no other engine has the GPU occupied.

```bash
export CITRI_MODEL='D:/models/Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00001-of-00002.gguf'
export CITRI_DRAFT='D:/models/Qwen4-35B-A3B-DFlash2-Q8_0.gguf' # optional
export CITRI_MMPROJ='D:/models/mmproj-Qwen4-35B-A3B-BF16.gguf' # optional
ruby -I../citri/lib -Ilib windows/service.rb
```

Defaults: `CITRI_HOST=127.0.0.1`, `CITRI_PORT=7072`, `CITRI_MODEL_ID=qwen4`, `CITRI_CONTEXT=220000`, `CITRI_CACHE_MIB=8192`, `CITRI_IDLE_SECONDS=900` (0 disables idle release), `CITRI_DRAFT_WIDTH=8` (2/4/8), `CITRI_DRAFT_CONFIDENCE=0.35` (0–1). `CITRON_ALLOWED_PEERS` is a comma-separated list of exact socket addresses, defaulting to loopback. No authentication or TLS: keep it private. By default this serves only the API. To enable chat at `/`, point `CITRI_UI` at a trusted, dedicated llama.cpp chat `dist` folder containing `index.html`. All files in that folder are served; never point it at a source or model directory. `/slots` reports residency; `timings` on completions includes prompt, decode and draft counts. Use `none` or `off` to disable reasoning, `medium` maps to `high`.

On RX 7900 XT with the tested Windows driver both maxBufferSize and maxMemoryAllocationSize are 2 GiB. Keep K/V inside the per-graph arenas, one live GPU session, RAM parking for other prompts and CPU vision rather than Linux sysfs-based GPU swapping. A parked session must fit the RAM budget. First use after idle reloads the graphs. Do not start a second benchmark while the production model is resident.
