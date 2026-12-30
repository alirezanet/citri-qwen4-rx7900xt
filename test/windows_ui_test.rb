require 'minitest/autorun'
require 'rack/mock'
require 'tmpdir'
require_relative '../windows/service'

class WindowsUiTest < Minitest::Test
  def test_explicit_ui_root_preserves_api_and_host_guard
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'index.html'), 'local chat')
      api = ->(_) { [200, {'content-type'=>'text/plain'}, ['engine']] }
      client = Rack::MockRequest.new(CitriWindows.app(api, '127.0.0.1', dir))
      assert_equal 'local chat', client.get('http://localhost/', "HTTP_HOST" => "localhost").body
      assert_equal 'engine', client.get('http://localhost/v1/models', "HTTP_HOST" => "localhost").body
      assert_equal 400, client.get('http://invalid.example/', "HTTP_HOST" => "invalid.example").status
      assert_raises(ArgumentError) { CitriWindows.app(api, '127.0.0.1', File.join(dir, 'missing')) }
    end
  end
end
