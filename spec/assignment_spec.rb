# frozen_string_literal: true

require 'spec_helper'

# rubocop:disable RSpec/DescribeClass
RSpec.describe 'Assignment script integration' do
  let(:bin) { File.expand_path('../assignment.rb', __dir__) }

  def run_assignment(file)
    `ruby #{bin} #{file} 2>&1` # capture stdout + stderr
  end

  context 'with a valid feed XML' do
    let(:feed_file) { fixture('sample.xml') }

    it 'runs successfully and prints batches info', :aggregate_failures do
      output = run_assignment(feed_file)
      expect(output).to match(/Received batch\s+\d+/)
      expect(output).to match(/Products:\s+\d+/)
      expect(output).to include('Done.')
    end
  end

  context 'with a missing feed file' do
    let(:feed_file) { fixture('does_not_exist.xml') }

    it 'prints an error message' do
      output = run_assignment(feed_file)
      expect(output).to include('File not found')
    end
  end

  context 'with an invalid XML feed' do
    let(:feed_file) { fixture('invalid_feed.xml') }

    it 'prints a parsing error' do
      output = run_assignment(feed_file)
      expect(output).to match(/Nokogiri::XML::SyntaxError/i)
    end
  end

  context 'with an incomplete XML feed' do
    let(:feed_file) { fixture('incomplete_feed.xml') }

    it 'processes successfully even with missing fields', :aggregate_failures do
      output = run_assignment(feed_file)
      expect(output).to match(/Received batch\s+\d+/)
      expect(output).to match(/Products:\s+\d+/)
      expect(output).to include('Done.')
    end
  end
end
# rubocop:enable RSpec/DescribeClass
