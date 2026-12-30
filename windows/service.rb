# Service entry point for the Windows build. No changes to Citri core.
# PromptCache reads these settings when the engine is loaded.
if $PROGRAM_NAME == __FILE__
  ENV['CITRI_DRAFT_WIDTH'] ||= '4'
  ENV['CITRI_DRAFT_CONFIDENCE'] ||= '0.50'
end

require 'citri/server'
require 'citri/engine/qwen4/rx7900xtx'
require 'webrick'

module CitriWindows
  def self.peer_filter(value)
    peers = value.split(',').map(&:strip)
    lambda do |req, _res|
      raise WEBrick::HTTPStatus::Forbidden unless peers.include?(req.peeraddr[3])
    end
  end

  module Slots
    private
    def slots
      super.map { |s| s.merge(resident: prompt_cache.resident?) }
    end
  end

  def self.app(engine, host, ui)
    if ui
      raise ArgumentError, 'CITRI_UI needs a chat distribution with index.html' unless File.file?(File.join(ui, 'index.html'))
      return Citri::Server.app(engine, ui, host: host)
    end
    lambda do |env|
      if Citri::Server.loopback?(host) && !Citri::Server.local_authority?(env['HTTP_HOST'])
        next [400, {'content-type' => 'text/plain'}, ['Invalid Host']]
      end
      engine.call(env)
    end
  end

  def self.run
    host = ENV.fetch('CITRI_HOST','127.0.0.1')
    port = Integer(ENV.fetch('CITRI_PORT','7072'))
    idle = Integer(ENV.fetch('CITRI_IDLE_SECONDS','900'))
    raise ArgumentError, 'idle timeout must be nonnegative' if idle.negative?
    peers = peer_filter(ENV.fetch('CITRON_ALLOWED_PEERS','127.0.0.1,::1'))
    engine = Citri::Engine::Qwen4::RX7900XTX.new(model: ENV.fetch('CITRI_MODEL'), model_id: ENV.fetch('CITRI_MODEL_ID','qwen4'),
      draft: ENV['CITRI_DRAFT'], mmproj: ENV['CITRI_MMPROJ'], context_size: Integer(ENV.fetch('CITRI_CONTEXT','262144')),
      gpu_sessions: 1, parallel: 1, reasoning: 'high', temperature: 1.0, top_p: 0.95, top_k: 20,
      min_p: 0, presence_penalty: 0, repetition_penalty: 1.0, cache_storage: :ram, cache_size: Integer(ENV.fetch('CITRI_CACHE_MIB','8192')))
    engine.extend(Slots)
    app = self.app(engine, host, ENV['CITRI_UI'])
    timer = Thread.new do
      loop do
        sleep [idle, 5].min
        begin
          warn 'Released idle GPU graph' if engine.prompt_cache.release_if_idle(idle)
        rescue StandardError => e
          warn "Idle release failed: #{e.message}"
        end
      end
    end if idle.positive?
    Rackup::Handler::WEBrick.run(app, Host: host, Port: port, AccessLog: [], RequestCallback: peers) do |server|
      %w[INT TERM].each { |signal| trap(signal) { server.shutdown } }
    end
  ensure
    timer&.kill&.join
    engine&.close
  end
end
CitriWindows.run if $PROGRAM_NAME == __FILE__
