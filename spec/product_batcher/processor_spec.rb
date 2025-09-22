# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ProductBatcher::Processor do
  subject(:processor) { described_class.new(xml_file) }

  let(:xml_file) { fixture('sample.xml') }
  let(:service) { instance_double(ExternalService) }

  before do
    allow(ExternalService).to receive(:new).and_return(service)
    allow(service).to receive(:call)
  end

  describe '#run' do
    it 'processes all products and sends at least one batch' do
      processor.run
      expect(service).to have_received(:call).at_least(:once)
    end

    context 'with an empty feed' do
      let(:xml_file) { fixture('empty.xml') }

      it 'does not raise any error' do
        processor.run
        expect { processor.run }.not_to raise_error
      end
    end
  end
end
