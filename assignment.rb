#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative 'lib/product_batcher/processor'

# Entry point for the assignment script.
# Validates command line arguments and runs the processor.
def run(argv)
  if argv.empty?
    puts 'Usage: ruby assignment.rb <feed.xml>'
    exit(1)
  end

  file_path = argv.first
  unless File.file?(file_path)
    puts "File not found: #{file_path}"
    exit(1)
  end

  ProductBatcher::Processor.new(file_path).run
  puts 'Done.'
end

# Only execute when run directly
run(ARGV) if __FILE__ == $PROGRAM_NAME
