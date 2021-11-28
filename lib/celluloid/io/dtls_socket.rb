require "socket"
require 'openssl'
require "resolv"

module Celluloid
  module IO
    # DTLSSocket is more like SSLSocket (over TCP) than UDPSocket.
    class DTLSSocket < Socket
      extend Forwardable

      def_delegators :to_io,
                     :cert,
                     :cipher,
                     :client_ca,
                     :peeraddr,
                     :peer_cert,
                     :peer_cert_chain,
                     :post_connection_check,
                     :verify_result,
                     :sync_close=

      def initialize(io, ctx = OpenSSL::SSL::DTLSContext.new)
        @context = ctx
        case io
        when Celluloid::IO::UDPSocket
          socket = OpenSSL::SSL::DTLSSocket.new(::IO.try_convert(io), @context)
        when OpenSSL::SSL::DTLSSocket
          socket = io
        end

        socket.sync_close = true if socket.respond_to?(:sync_close=)
        super(socket)
      end

      # Wait until the socket is readable
      def wait_readable; Celluloid::IO.wait_readable(self); end

      def accept(newsock)
        newio = to_io.accept_nonblock(newsock)
        return self.class.new(newio, @context)
      rescue ::IO::WaitReadable
        wait_readable
        retry
      rescue ::IO::WaitWritable
        wait_writable
        retry
      rescue
        puts "celluloid nonblock: #{$!}"
      end

      def recvfrom(size, flags)
        byebug
        to_io.sysread(size)
      end

      def recvfrom_nonblock(size, flags)
        byebug
        to_io.sysread_nonblock(size)
      rescue ::IO::WaitReadable
        wait_readable
        retry
      end

    end
  end
end
