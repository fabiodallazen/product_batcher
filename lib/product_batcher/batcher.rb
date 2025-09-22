# frozen_string_literal: true

require 'json'

module ProductBatcher
  # Accumulates products and emits JSON batches under a size limit
  #
  # This class is used by the Processor to build batches of products in memory
  # and automatically flush them when the total size exceeds the configured limit.
  # The flush at the end ensures even the last batch (possibly smaller than max_bytes) is sent.
  class Batcher
    DEFAULT_MAX_BYTES = 5 * 1_048_576 # 5 MB

    class OversizedItemError < StandardError; end

    def initialize(max_bytes: DEFAULT_MAX_BYTES)
      @max_bytes = max_bytes
      reset!
    end

    # Adds a product to the batch.
    # If adding the item would exceed the batch size limit, yields the current batch first.
    # The product is always stored after a flush (if needed).
    def add(product)
      json, bytes = serialize(product)
      validate_item_size(bytes)

      # Automatically flush current batch if adding this item would exceed limit
      if batch_will_exceed_limit?(bytes) && block_given?
        yield current_batch_json
        reset!
      end

      store_item(json, bytes)
      nil
    end

    # Flushes any remaining items and resets batch state.
    # Typically called by the Processor after all products have been added.
    # Ensures that the last batch, which may be smaller than max_bytes, is also sent.
    def flush
      return if @items.empty?

      yield current_batch_json if block_given?
      reset!
    end

    private

    # Validates if a single item fits within the maximum batch size
    def validate_item_size(bytes)
      return if bytes <= @max_bytes

      raise OversizedItemError, "Item size #{bytes} exceeds batch limit #{@max_bytes}"
    end

    # Serialize a product to JSON and get its byte size
    def serialize(product)
      json = JSON.generate(product)
      [json, json.bytesize]
    end

    # Returns true if adding new_item_bytes would exceed the batch size limit
    def batch_will_exceed_limit?(new_item_bytes)
      comma_bytes = @items.empty? ? 0 : 1
      (@sum_bytes + new_item_bytes + comma_bytes) > @max_bytes
    end

    # Stores the item in the batch
    def store_item(json, bytes)
      @items << json
      @sum_bytes += bytes
    end

    # Generates JSON string representing the current batch
    def current_batch_json
      "[#{@items.join(',')}]"
    end

    # Resets the batch to an empty state
    def reset!
      @items = []
      @sum_bytes = 0
    end
  end
end
