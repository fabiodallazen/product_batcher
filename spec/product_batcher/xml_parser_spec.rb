# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ProductBatcher::XmlParser do
  let(:file_path) { fixture('sample.xml') }
  let(:parser) { described_class.new(file_path) }

  describe '#each_product' do
    it 'yields parsed products', :aggregate_failures do
      products = []
      parser.each_product { |p| products << p }

      expect(products).not_to be_empty
      expect(products.first).to include(:id, :title, :description)
    end
  end

  describe '#extract_id' do
    it 'extracts Google namespace id if present' do
      xml = '<item><g:id xmlns:g="http://base.google.com/ns/1.0">123</g:id></item>'
      doc = Nokogiri::XML(xml)
      id = parser.send(:extract_id, doc)
      expect(id).to eq('123')
    end

    it 'falls back to plain <id> if Google namespace missing' do
      xml = '<item><id>456</id></item>'
      doc = Nokogiri::XML(xml)
      id = parser.send(:extract_id, doc)
      expect(id).to eq('456')
    end
  end
end
