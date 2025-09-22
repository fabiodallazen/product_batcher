# frozen_string_literal: true

require 'bundler/setup'
require 'rspec'
require 'nokogiri'
require 'json'

require_relative '../lib/product_batcher/xml_parser'
require_relative '../lib/product_batcher/batcher'
require_relative '../lib/product_batcher/processor'

def fixture(file_name)
  File.expand_path("fixtures/#{file_name}", __dir__)
end

RSpec.configure do |config|
  # Suppress output for all examples by default
  config.around do |example|
    # Redirect stdout/stderr to /dev/null temporarily
    original_stdout = $stdout
    original_stderr = $stderr
    $stdout = File.open(File::NULL, 'w')
    $stderr = File.open(File::NULL, 'w')

    example.run
  ensure
    $stdout.close
    $stderr.close
    $stdout = original_stdout
    $stderr = original_stderr
  end
end
