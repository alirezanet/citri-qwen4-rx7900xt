require_relative 'prompt_cache_test'

class PromptCacheTest
  def test_idle_park_and_wake
    with_cache do |cache|
      assert_equal 0,warm(cache,[1,2,3,4])
      refute cache.release_if_idle(900)
      assert cache.release_if_idle(0)
      refute cache.resident?
      assert_equal 3,warm(cache,[1,2,3,4])
    end
  end

  def test_idle_ignores_queued_generation
    with_cache do |cache|
      warm(cache,[1,2,3,4])
      gpu = cache.instance_variable_get(:@gpu)
      worker = nil
      gpu.synchronize do
        worker = Thread.new { warm(cache,[1,2,3,4,5]) }
        Thread.pass until gpu.wanted? || !worker.alive?
        refute cache.release_if_idle(0)
        assert cache.resident?
      end
      worker.value
      refute cache.release_if_idle(900)
    end
  end

  def test_session_limit_for_windows
    engine = Citri::Engine::Qwen4::RX7900XTX
    plan = engine::PromptCache.session_plan { 3 }
    Gem.win_platform? ? assert_nil(plan) : assert_equal(3, plan.call)
  end
end
