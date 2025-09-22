# frozen_string_literal: true

require 'nokogiri'

module ProductBatcher
  # Streams XML <item> nodes from a feed and yields normalized product hashes.
  #
  # Uses Nokogiri::XML::Reader to parse XML efficiently without loading the
  # entire document into memory.
  #
  # Each product hash contains:
  #   - :id          (from <g:id> or <id>)
  #   - :title       (from <title>)
  #   - :description (from <description>)
  class XmlParser
    GOOGLE_NS = 'http://base.google.com/ns/1.0'

    # Initializes the parser with a file path to the XML feed
    # @param file_path [String] path to XML feed
    def initialize(file_path)
      @file_path = file_path
    end

    # Iterates over each product in the XML feed and yields a normalized hash
    #
    # Uses streaming parsing to handle large XML files efficiently.
    #
    # @yield [Hash] yields a product hash for each <item> node
    def each_product
      File.open(@file_path) do |f|
        Nokogiri::XML::Reader.from_io(f).each do |node|
          next unless item_node?(node)

          product = parse_item(node.outer_xml)
          yield product if product
        end
      end
    end

    private

    # Returns true if the current node is an <item> element
    def item_node?(node)
      node.node_type == Nokogiri::XML::Reader::TYPE_ELEMENT && node.name == 'item'
    end

    # Parses a single <item> node into a normalized hash
    # @param xml [String] XML content of the item node
    # @return [Hash, nil] product hash or nil if parsing fails
    def parse_item(xml)
      doc = Nokogiri::XML(xml)
      {
        id: extract_id(doc),
        title: extract_text(doc, './/title'),
        description: extract_text(doc, './/description')
      }
    rescue StandardError => e
      warn "XmlParser: failed to parse item: #{e.class}: #{e.message}"
      nil
    end

    # Extracts the product ID, preferring <g:id> with Google namespace
    def extract_id(doc)
      node = doc.at_xpath('.//g:id', 'g' => GOOGLE_NS) || doc.at_xpath('.//id')
      node&.text.to_s.strip
    end

    # Extracts text content from the given XPath
    def extract_text(doc, xpath)
      node = doc.at_xpath(xpath)
      node&.text.to_s.strip
    end
  end
end
