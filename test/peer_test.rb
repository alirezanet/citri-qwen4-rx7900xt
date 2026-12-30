require 'minitest/autorun'
require_relative '../lib/citron/server'

class PeerTest < Minitest::Test
  def test_allow_only_explicit_peers
    filter = Citron::Server.peer_filter('127.0.0.1,192.0.2.3')
    request = Struct.new(:peeraddr)
    filter.call(request.new(['AF_INET',1,'name','192.0.2.3']),nil)
    assert_raises(WEBrick::HTTPStatus::Forbidden) do
      filter.call(request.new(['AF_INET',1,'127.0.0.1','192.0.2.4']),nil)
    end
    assert_nil Citron::Server.peer_filter(nil)
  end
end
