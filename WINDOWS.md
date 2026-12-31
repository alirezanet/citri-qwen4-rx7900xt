# Citri on Windows 11 · Radeon RX 7900 XT

This branch integrates `kazuho/citri-qwen4-rx7900xtx` commit `0c37c9a0a33e9efcb31ba9e3f0d2bf01630b222b`, not the legacy portable Citron ABI. It adapts Windows mappings, prefetch and the arena cap from `rekaXua/citron_windows`. Use the matching engine, native extension, shaders and separate Citri core together. Never overlay this tree on a Citron installation.

The Windows idle timer counts queued and active requests and waits for background checkpoint work under the core GPU lock before releasing the graph. Use core 0.2.6 with this build.

## Build

Use Git for Windows with Git LFS. From the engine checkout in Git Bash:

```bash
git submodule update --init --depth 1
git -C deps/qwen4-langfix lfs pull
git clone https://github.com/kazuho/citri.git ../citri
git -C ../citri checkout --detach 203cd5b8bfc3abad74ba6df7aa7f948e7d214cfd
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

## Launcher settings

The Windows launcher serves model `qwen4` at `http://127.0.0.1:7072/v1` by default. Set environment variables before starting `windows/service.rb` to override these values.

| Variable | Default | Purpose |
| --- | --- | --- |
| `CITRI_CONTEXT` | `262144` | Context capacity in tokens (256K) |
| `CITRI_DRAFT_WIDTH` | `4` | DFlash2 width: 2, 4 or 8 |
| `CITRI_DRAFT_CONFIDENCE` | `0.50` | DFlash2 confidence threshold: 0 to 1 |
| `CITRI_CACHE_MIB` | `8192` | Prompt cache in system RAM (MiB) |
| `CITRI_IDLE_SECONDS` | `900` | Seconds before GPU release; 0 disables it |
| `CITRI_HOST` | `127.0.0.1` | Listen address |
| `CITRI_PORT` | `7072` | Listen port |
| `CITRI_MODEL_ID` | `qwen4` | API model name |

With the model and drafter above at 256K, total dedicated GPU memory use on the test PC was about 18.6 GiB of 20 GiB, including other applications. If VRAM is tight, try `export CITRI_CONTEXT=220000` before launching. The draft settings only apply when `CITRI_DRAFT` is set.

`CITRON_ALLOWED_PEERS` is a comma-separated list of exact socket addresses, defaulting to loopback. No authentication or TLS: keep it private. By default this serves only the API. To enable chat at `/`, point `CITRI_UI` at a trusted, dedicated llama.cpp chat `dist` folder containing `index.html`. All files in that folder are served; never point it at a source or model directory. `/slots` reports residency; `timings` on completions includes prompt, decode and draft counts. Use `none` or `off` to disable reasoning, `medium` maps to `high`.

On RX 7900 XT with the tested Windows driver both maxBufferSize and maxMemoryAllocationSize are 2 GiB. Keep K/V inside the per-graph arenas, one live GPU session, RAM parking for other prompts and CPU vision rather than Linux sysfs-based GPU swapping. A parked session must fit the RAM budget. First use after idle reloads the graphs. Do not start a second benchmark while the production model is resident.

## Windows precision check

Use `bash windows/build.sh`, not just `rake compile`. After workspace generation the Windows build uses SPIRV-Tools to mark floating-point operations in selected decode, projection and feed-forward shaders `NoContraction`. It preserves explicit FMA instructions and validates each module. This addresses an observed mismatch between batched verification and sequential decoding on driver 32.0.32031.5009, even after the upstream DeltaNet update. Rebuild and recheck when changing the driver, toolchain or shader set.

With the API unloaded and the model path set, run from UCRT64:

```bash
ruby -I../citri/lib -Ilib diagnostics/bench-qwen4-verifier --context-size 262144 "$CITRI_MODEL" prompt.txt
```

Use a nonempty plain-text prompt well inside the window. Expect all 29 accepted-prefix cases to match, including full next-token logits. Test multiple prompt lengths. This is a regression check, not a proof of equality for every input. Use the RAM cache on Windows: upstream file-spill tests that unlink an open file fail on this platform.

## Agent benchmark

Set `CITRI_DRAFT` as shown above and use the launcher defaults for the 4 / 0.50 run. To reproduce the 8 / 0.35 baseline, set `export CITRI_DRAFT_WIDTH=8 CITRI_DRAFT_CONFIDENCE=0.35` before starting a fresh server. Keep `CITRI_CONTEXT=262144` for both runs.

From the checkout in a second shell with Python 3.10+:

```bash
python -B benchmarks/test_agent.py
python -B benchmarks/agent.py --port 7072 --seeds 42 314 610
```

Use an idle, freshly launched server per run. The script contacts loopback only. It checks read-file tool selection and then replays a synthetic tool result with a shared build log. It never reads a real repository or executes a tool. `warm_tps` includes requests reusing more than 90% of input. `median_stream` also includes the first long request, but measures only the output interval. Check `warm_count`, the individual token counts and `tool_success` before comparing. If a prior run left a warm prefix, restart the test server. Keep model, driver and seeds fixed; alternate configurations to reduce ordering effects.
