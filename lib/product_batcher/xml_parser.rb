# frozen_string_literal: true

require 'nokogiri'

module ProductBatcher
  # Streams XML <item> nodes from a feed and yields normalized product hashes.
  #
  # Uses Nokogiri::XML::Reader for memory-efficient streaming parsing.
  #
  # Each product hash contains at least:
  #   - :id
  #   - :title
  #   - :description
  # Additional fields can be added via `fields_to_extract`.
  #
  # Example:
  #   fields_to_extract = {
  #     brand: ['.//g:brand', './/brand'],
  #     price: ['.//g:price']
  #   }
  #   parser = XmlParser.new('feed.xml', fields_to_extract: fields_to_extract)
  class XmlParser
    GOOGLE_NS = 'http://base.google.com/ns/1.0'
    DEFAULT_FIELDS = {
      id: ['.//g:id', './/id'],
      title: ['.//title'],
      description: ['.//description']
    }.freeze

    # @param file_path [String] path to XML feed
    # @param fields_to_extract [Hash] optional hash defining additional fields and XPaths
    def initialize(file_path, fields_to_extract: {})
      @file_path = file_path
      @fields = DEFAULT_FIELDS.merge(fields_to_extract)
    end

    # Iterates over each <item> in the XML feed and yields a normalized hash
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

    def item_node?(node)
      node.node_type == Nokogiri::XML::Reader::TYPE_ELEMENT && node.name == 'item'
    end

    def parse_item(xml)
      # ensure valid UTF-8 encoding to avoid parse errors
      doc = Nokogiri::XML(xml.encode('UTF-8', invalid: :replace, undef: :replace, replace: ''))
      @fields.transform_values do |xpaths|
        extract_first_matching(doc, xpaths)
      end
    rescue StandardError => e
      warn "XmlParser: failed to parse item: #{e.class}: #{e.message}"
      nil
    end

    # Returns the first matching non-empty text from the provided XPaths
    # Returns '' if none found
    def extract_first_matching(doc, xpaths)
      xpaths.each do |xpath|
        text = xpath_lookup(doc, xpath)&.text.to_s.strip
        return text unless text.empty?
      end
      ''
    end

    # Handles Google namespace automatically if XPath contains 'g:'
    def xpath_lookup(doc, xpath)
      if xpath.include?('g:')
        doc.at_xpath(xpath, 'g' => GOOGLE_NS)
      else
        doc.at_xpath(xpath)
      end
    end
  end
end
