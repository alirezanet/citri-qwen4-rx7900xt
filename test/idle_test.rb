require 'minitest/autorun'
require_relative '../lib/citron/server'

class IdleTest < Minitest::Test
  def test_idle_only_when_free_and_after_deadline
    server = Citron::Server.allocate
    slot = Mutex.new
    server.instance_variable_set(:@slot, slot)
    server.instance_variable_set(:@last_use, 10)
    server.instance_variable_set(:@idle_seconds, 5)
    cache = Citron::PromptCache.new(nil,nil,128)
    server.instance_variable_set(:@cache, cache)
    cache.instance_variable_set(:@target, Struct.new(:tokens).new([]))
    refute server.sleep_if_idle(14)
    slot.synchronize { refute server.sleep_if_idle(16) }
    assert server.sleep_if_idle(16)
    refute cache.resident?
    refute server.sleep_if_idle(20)
  end
end
