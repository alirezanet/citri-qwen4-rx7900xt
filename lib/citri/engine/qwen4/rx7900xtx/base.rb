module Citri
  module Engine
    module Qwen4
      # Qwen4-35B-A3B on an RX 7900 XTX (RDNA3) through Vulkan. Defined in
      # rx7900xtx.rb; its parts nest here.
      class RX7900XTX
        # AMD's Windows Vulkan driver reports a 2 GiB maxBufferSize even
        # where maxStorageBufferRange is almost 4 GiB. Split before binding.
        MAX_ARENA_BYTES = Gem.win_platform? ? 0x8000_0000 : 0xffff_ffff
        ROOT = File.expand_path('../../../../..', __dir__)
      end
    end
  end
end
