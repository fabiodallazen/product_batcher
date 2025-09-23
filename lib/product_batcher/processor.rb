# frozen_string_literal: true

require_relative 'xml_parser'
require_relative 'batcher'
require_relative '../../external_service'

module ProductBatcher
  # Processor orchestrates parsing, batching, and sending products to an external service.
  #
  # Streaming design: products are proc essed one by one, batches are emitted
  # whenever the batcher exceeds the maximum size.
  class Processor
    # Initializes the processor.
    #
    # @param feed_file [String] path to XML feed
    # @param batcher [Batcher] optional batcher (for dependency injection)
    # @param service [ExternalService] optional service (for dependency injection)
    def initialize(feed_file, batcher: Batcher.new, service: ExternalService.new)
      @parser = XmlParser.new(feed_file)
      @batcher = batcher
      @service = service
    end

    # Executes the processing pipeline: iterates products and flushes remaining items.
    def run
      @parser.each_product { |product| process_product(product) }
      flush_remaining
    rescue StandardError => e
      warn "Processor: Error #{e.class}: #{e.message}"
      exit(1)
    end

    private

    # Add a product to the batcher and send batch if needed.
    #
    # @param product [Hash]
    def process_product(product)
      @batcher.add(product) { |batch_json| send_batch(batch_json) }
    end

    # Flush remaining items in the batcher.
    def flush_remaining
      @batcher.flush { |batch_json| send_batch(batch_json) }
    end

    # Sends a batch to the external service.
    #
    # @param batch_json [String]
    def send_batch(batch_json)
      @service.call(batch_json)
    end
  end
end
