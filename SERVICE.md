# Service branch (Windows)

Based on the portable Windows release `5dc5e4a`. Keep the native extension and shaders matched to that release. To use the portable build, overlay `bin/citron`, `lib/citron/server.rb` and `lib/citron/prompt_cache.rb` under the bundle's `citron/` folder. Do not copy model files into the source tree.

Example arguments for `citron.exe` under NSSM (use the bundle root as working directory):

```
--listen 127.0.0.1:7071 --model-id qwen4 --model FIRST_SHARD.gguf --sleep-idle-seconds 900 --cache-storage ram --cache-size 8192 --cache-sessions 4
```

Use a low-privilege service account with read access to weights and a separate writable log directory. Test Vulkan inference in the service session before enabling delayed automatic start. The API has no built-in authentication: keep loopback binding by default. `CITRON_ALLOWED_PEERS` optionally restricts HTTP requests to a comma-separated list of exact socket peer addresses. This is not authentication; use firewall rules and never expose the server publicly.

- Idle release is opt-in. The timer never interrupts generation. The next completion recreates the graph; `/slots` reports `resident`. A session that fits the existing cache budget can resume. Caches are not durable across service restarts.
- `--draft` enables DFlash2. `--server-draft-width` (2, 4, 8; default 8) and `--server-draft-confidence` (0..1, default 0.35) apply to the server. Check stderr for accepted and proposed tokens. Only width 8 has been exercised on the RX 7900 XT with this branch.
- `/props` advertises vision when a projector is loaded. Chat clients may use `none` for `off` and `medium` for `high` (Qwen4 has no native medium setting).

With the matching build directory and Ruby dependencies, run `ruby -Ilib -e 'Dir["test/*_test.rb"].each { |t| require_relative t }'`. For a live smoke test, use a short idle timeout, repeat the same long prompt after `resident` becomes false, and check `usage.prompt_tokens_details.cached_tokens` and GPU memory before and after.
