# Keep decode, verification and commit consistent on the Windows AMD driver.
# The upstream DeltaNet shader already uses precise. Protect matching arithmetic
# in the surrounding kernels as well, without changing explicit GLSL fma calls.
require 'open3'
require 'tempfile'

module WindowsPrecision
  SHADERS = %w[
    decode_qwen4 decode_qwen4_prompt decode_qwen4_prompt_strided qwen4_delta_input
    prepare prepare_prompt prepare_prompt_strided tile_matvec tile_prompt
    qwen4_verify2 qwen4_verify4 qwen4_verify_partial
    qwen4_ffn_down qwen4_ffn_gate qwen4_ffn_input qwen4_ffn_plan
    qwen4_ffn_reuse_gate qwen4_ffn_verify_down qwen4_ffn_verify_input
  ].freeze

  def self.protect(text)
    done = text.scan(/OpDecorate (%\d+) NoContraction/).flatten
    ids = text.scan(/(%\d+) = Op(?:FAdd|FSub|FMul|FDiv|VectorTimesScalar) /).flatten - done
    return text if ids.empty?
    pos = text.index('OpDecorate ') or raise 'missing SPIR-V annotation section'
    text.dup.insert(pos, ids.map { |id| "OpDecorate #{id} NoContraction\n" }.join)
  end

  def self.apply(path)
    source, status = Open3.capture2('spirv-dis', '--raw-id', path)
    raise "Cannot disassemble #{path}" unless status.success?
    result = protect(source)
    if result == source
      system('spirv-val', '--target-env', 'vulkan1.3', path, exception: true)
      return
    end
    Tempfile.create(['precision', '.spv'], File.dirname(path)) do |tmp|
      tmp.close
      _, status = Open3.capture2('spirv-as', '--target-env', 'vulkan1.3', '-o', tmp.path, '-', stdin_data: result)
      raise "Cannot assemble #{path}" unless status.success?
      system('spirv-val', '--target-env', 'vulkan1.3', tmp.path, exception: true)
      File.rename(tmp.path, path)
    end
  end
end

if $PROGRAM_NAME == __FILE__
  %w[build build/workspace].each do |dir|
    WindowsPrecision::SHADERS.each { |name| WindowsPrecision.apply("#{dir}/#{name}.spv") }
  end
end
