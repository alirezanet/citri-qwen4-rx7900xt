require 'minitest/autorun'
require_relative '../windows/service'

class WindowsPeerTest < Minitest::Test
  def test_peer_is_the_socket_address
    filter = CitriWindows.peer_filter('127.0.0.1, 192.0.2.1')
    peer = Struct.new(:peeraddr)
    filter.call(peer.new([nil,nil,nil,'192.0.2.1']), nil)
    assert_raises(WEBrick::HTTPStatus::Forbidden) { filter.call(peer.new([nil,nil,nil,'192.0.2.2']), nil) }
  end
end
