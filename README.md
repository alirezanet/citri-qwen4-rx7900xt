# Citri for Qwen4 on the Radeon RX 7900 XT · Windows 11

This Windows port of **Citri 0.2.2** runs Qwen4-35B-A3B on the **20 GB AMD Radeon RX 7900 XT** using Vulkan. It serves an OpenAI-compatible API with streaming, tool calls and optional DFlash2 speculative decoding.

[Build on Windows](WINDOWS.md#build) · [Run the API](WINDOWS.md#run-the-api) · [Reproduce the benchmark](WINDOWS.md#agent-benchmark)

## Recommended settings for coding agents

For long conversations with tool calls, the **256K agent preset** delivered **180.8 tok/s** on cached requests in our [41K-token benchmark](#rx-7900-xt-measurements). The launcher does not select this preset automatically.

| Environment variable | Launcher default | Tested agent preset |
| --- | ---: | ---: |
| `CITRI_CONTEXT` | 220,000 | 262,144 |
| `CITRI_DRAFT_WIDTH` | 8 | 4 |
| `CITRI_DRAFT_CONFIDENCE` | 0.35 | 0.50 |

After setting the [model and draft paths](WINDOWS.md#run-the-api), run these commands from the checkout in MSYS2 UCRT64:

```bash
export CITRI_CONTEXT=262144 CITRI_DRAFT_WIDTH=4 CITRI_DRAFT_CONFIDENCE=0.50
ruby -I../citri/lib -Ilib windows/service.rb
```

The default API base is `http://127.0.0.1:7072/v1` and the model ID is `qwen4`. The draft settings only apply when `CITRI_DRAFT` is set. If other applications need more VRAM, reduce the context capacity first.

## What changes on the XT?

- **Long context within Windows allocation limits.** The tested driver caps a single allocation at 2 GiB. This port splits the model into smaller buffers and keeps the attention cache with each group of layers instead of using one large allocation.
- **One active GPU session, with a RAM cache.** After 15 idle minutes the service releases the model from VRAM. A matching prompt can reuse cached work after the model reloads.
- **Native Windows build.** MSYS2 UCRT64 builds the extension and shaders. Images use a CPU projector. DFlash2 is optional; the API reports proposed and accepted draft tokens.
- **Windows shader precision fix.** Use `bash windows/build.sh` rather than `rake compile` alone. The Windows build adds a precision pass to keep speculative verification consistent with sequential decoding. On AMD driver `32.0.32031.5009`, all 29 [verification cases](WINDOWS.md#windows-precision-check) passed on each of three prompts, including full next-token logits. Recheck after driver or shader changes.

## RX 7900 XT measurements

Windows 11, Ryzen 7 7800X3D, RX 7900 XT (20 GB), 64 GB RAM, GSQ-RCO-IQ3_XXS, BF16 n-gram and Q8_0 DFlash2. These are measurements on one machine, not guaranteed rates.

### Agent workload · 0.2.2, 262,144-token capacity

The [synthetic benchmark](benchmarks/agent.py) covers code review, patch writing, tests and debugging with high reasoning, a tool schema, a fixed tool result and about 41K prompt tokens. Two runs per configuration, in 8/4/4/8 order; each run uses three seeds and twelve 512-token generations. The tool selection checks are separate. No generated code is executed.

| Draft width / confidence | Median streamed decode (tok/s) | Cached request throughput (tok/s) | Mean cached time per reply |
| --- | ---: | ---: | ---: |
| 8 / 0.35 (launcher default) | 171.2 | 165.7 | 3.09 s |
| 4 / 0.50 (agent preset) | 187.7 | 180.8 | 2.83 s |

Streamed decode measures first to last output, including reasoning. Cached throughput divides total output by total request time across 22 warm turns per configuration, including prompt processing but excluding external tools. Each run also includes a cold-prefix request. This measures speed, not task completion or code quality. Lowering the draft width can slow predictable code generation.

### Short prompts · historical 0.2.1 baseline

At 220,000-token capacity with reasoning off, temperature 1, top-p 0.95, top-k 20 and seed 42, median decode across three warm runs was **305 tok/s** for a C# LRU cache and **151 tok/s** for creative writing (384 tokens each). The C# result is not an agent throughput estimate. A separate 9,285-token retrieval prompt processed at 3,742 tok/s. The configured window size is not a full-window accuracy test.

## Project lineage

This is a Windows fork of [Kazuho's Citri engine](https://github.com/kazuho/citri-qwen4-rx7900xtx), incorporating work from [rekaXua's Windows port](https://github.com/rekaXua/citron_windows). It uses the separate [Citri runtime](https://github.com/kazuho/citri). `Qwen4/RX7900XTX` remains the upstream engine identifier, not a requirement to own an XTX. The older portable Citron service is archived under the [legacy-service-windows tag](https://github.com/alirezanet/citri-qwen4-rx7900xt/tree/legacy-service-windows).

See [upstream instructions for the XTX](UPSTREAM.md) and [upstream benchmark tables](benchmark.md) for reference. Their defaults and results differ from the Windows XT setup.
