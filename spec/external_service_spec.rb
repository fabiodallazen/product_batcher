# frozen_string_literal: true

require 'spec_helper'
require 'json'

RSpec.describe ExternalService do
  let(:service) { described_class.new }
  let(:batch) { JSON.generate([{ id: '1', title: 'T', description: 'D' }]) }

  it 'increments batch number on each call', :aggregate_failures do
    expect { service.call(batch) }
      .to output(/Received batch\s*1/).to_stdout

    expect { service.call(batch) }
      .to output(/Received batch\s*2/).to_stdout
  end

  it 'prints batch size in MB and product count' do
    output = capture_stdout { service.call(batch) }

    aggregate_failures do
      expect(output).to include('Size:')
      expect(output).to include('Products:')
      expect(output).to match(/Products:\s*1/)
    end
  end

  def capture_stdout
    original_stdout = $stdout
    $stdout = StringIO.new
    yield
    $stdout.string
  ensure
    $stdout = original_stdout
  end
end
