# frozen_string_literal: true

require_relative 'xml_parser'
require_relative 'batcher'
require_relative '../../external_service'

module ProductBatcher
  # Orchestrates parsing, batching, and sending products to the external service.
  #
  # This class coordinates the full pipeline:
  #   1. Parsing an XML feed using XmlParser.
  #   2. Adding products to the Batcher, which handles batch size limits.
  #   3. Sending JSON batches to the ExternalService.
  #
  # Batching is done automatically based on byte size. The Processor ensures that
  # any remaining items (less than a full batch) are flushed at the end.
  class Processor
    # Initializes the Processor with the XML feed file
    # @param feed_file [String] path to the XML feed
    def initialize(feed_file)
      @parser = XmlParser.new(feed_file)
      @batcher = Batcher.new
      @service = ExternalService.new
    end

    # Executes the full processing pipeline
    #
    # Iterates over each product in the feed, adds it to the batcher,
    # and sends batches to the external service whenever a batch is full.
    # After processing all products, it flushes any remaining items.
    #
    # Any unexpected errors are logged and terminate the program.
    def run
      @parser.each_product do |product|
        @batcher.add(product) { |batch_json| @service.call(batch_json) }
      end

      # Flush remaining items that didn't fill a full batch
      @batcher.flush { |batch_json| @service.call(batch_json) }
    rescue StandardError => e
      warn "Processor: Error #{e.class}: #{e.message}"
      exit(1)
    end
  end
end
