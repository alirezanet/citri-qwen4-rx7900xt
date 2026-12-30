require 'minitest/autorun'
require_relative '../lib/citri/engine/qwen4/rx7900xtx/base'

class WindowsArenaTest < Minitest::Test
  def test_windows_buffer_limit
    engine = Citri::Engine::Qwen4::RX7900XTX
    assert engine.const_defined?(:MAX_ARENA_BYTES, false)
    assert_equal(Gem.win_platform? ? 0x8000_0000 : 0xffff_ffff, engine::MAX_ARENA_BYTES)
  end
end
