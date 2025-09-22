# frozen_string_literal: true

require 'json'

module ProductBatcher
  # Batcher accumulates JSON items and emits full batches
  # whenever the maximum size would be exceeded.
  # Designed for streaming: batches are yielded to the caller.
  class Batcher
    MAX_BYTES = 5 * 1024 * 1024 # 5 MB

    # Raised when a single item is too large to fit in a batch.
    class OversizedItemError < StandardError; end

    # @param max_bytes [Integer] maximum batch size in bytes (default 5MB)
    def initialize(max_bytes: MAX_BYTES)
      @max_bytes = max_bytes
      reset!
    end

    # Add an item to the current batch.
    # If the item does not fit, the current batch is flushed first.
    #
    # @param item [Hash] product data
    # @yield [String] the flushed batch as a JSON array
    # @raise [OversizedItemError] if a single item exceeds max_bytes
    def add(item, &block)
      json_item = JSON.dump(item)
      validate_size!(json_item)
      flush(&block) if will_exceed?(json_item)
      append(json_item)
    end

    # Flush the current batch and reset the buffer.
    #
    # @yield [String] the flushed batch as a JSON array
    def flush
      return if @items.empty?

      yield build_batch if block_given?
      reset!
    end

    private

    def validate_size!(json_item)
      return if json_item.bytesize <= @max_bytes

      raise OversizedItemError, "Item size #{json_item.bytesize} exceeds batch limit #{@max_bytes}"
    end

    def will_exceed?(json_item)
      @sum_bytes + json_item.bytesize + comma_bytes > @max_bytes
    end

    def append(json_item)
      @items << json_item
      @sum_bytes += json_item.bytesize + comma_bytes
    end

    def comma_bytes
      @items.empty? ? 0 : 1
    end

    def build_batch
      "[#{@items.join(',')}]"
    end

    def reset!
      @items = []
      @sum_bytes = 2 # brackets []
    end
  end
end
