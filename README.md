# Citri for Qwen4 on the Radeon RX 7900 XT · Windows 11

This fork targets the **20 GB AMD Radeon RX 7900 XT** on Windows. It runs Qwen4-35B-A3B through Vulkan, with optional DFlash2 speculative decoding and an OpenAI-compatible API. [Build and run on Windows →](WINDOWS.md)

## What changes on the XT?

- **Long context within Windows allocation limits.** The tested driver caps a single allocation at 2 GiB. This port splits the model into smaller buffers and keeps the attention cache with each group of layers instead of using one large allocation. The Windows launcher defaults to a 220,000-token window.
- **One active GPU session, with a RAM cache.** After 15 idle minutes the service releases the model from VRAM. A matching prompt can reuse cached work after the model reloads.
- **Native Windows build.** MSYS2 UCRT64 builds the extension and shaders. Images use a CPU projector. DFlash2 is optional; the API reports proposed and accepted draft tokens.

## RX 7900 XT measurements

Windows 11, Ryzen 7 7800X3D, 64 GB RAM, GSQ-RCO-IQ3_XXS target, BF16 n-gram table, Q8_0 DFlash2, 220,000-token capacity. Medians of three warm runs on one machine; these are not guaranteed speeds.

| Workload | Tokens/s |
| --- | ---: |
| Prefill · 9,285 uncached tokens, repeated text with a retrieval question | 3,742 |
| Decode · C# LRU cache, 384 output tokens | 305 |
| Decode · creative writing, 384 output tokens | 151 |

Generation used short prompts, reasoning off, temperature 1, top-p 0.95, top-k 20 and seed 42. A separate 71,070-token retrieval test recovered all three codes. The configured window size is not a full-window accuracy test. Draft acceptance, context and workload affect speed.

## Project lineage

This is a Windows fork of [Kazuho's Citri engine](https://github.com/kazuho/citri-qwen4-rx7900xtx), incorporating work from [rekaXua's Windows port](https://github.com/rekaXua/citron_windows). It uses the separate [Citri runtime](https://github.com/kazuho/citri). `Qwen4/RX7900XTX` remains the upstream engine identifier, not a requirement to own an XTX. The older portable Citron service is archived under the [legacy-service-windows tag](https://github.com/alirezanet/citri-qwen4-rx7900xt/tree/legacy-service-windows).

See [upstream instructions for the XTX](UPSTREAM.md) and [upstream benchmark tables](benchmark.md) for reference. Their defaults and results differ from the Windows XT setup.
