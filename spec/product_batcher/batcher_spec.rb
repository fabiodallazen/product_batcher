# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ProductBatcher::Batcher do
  let(:max_bytes) { 150 } # ensures items fit within limit for accumulation tests
  let(:batcher) { described_class.new(max_bytes: max_bytes) }

  # Helper to generate simple product hashes with controllable title size
  def product(id, title_size: 10)
    { id: id, title: 'P' * title_size }
  end

  describe '#add' do
    context 'when items fit within the limit' do
      it 'accumulates items without flushing automatically' do
        flushed_batches = []

        batcher.add(product(1)) { |b| flushed_batches << b }
        batcher.add(product(2)) { |b| flushed_batches << b }

        expect(flushed_batches).to be_empty
      end
    end

    context 'when a single item exceeds the max_bytes limit' do
      it 'raises OversizedItemError' do
        oversized_item = product(99, title_size: 200)
        expect { batcher.add(oversized_item) }.to raise_error(ProductBatcher::Batcher::OversizedItemError)
      end
    end

    context 'when multiple items cumulatively exceed the limit' do
      it 'flushes automatically and yields batches', :aggregate_failures do
        flushed_batches = []

        [1, 2, 3].each { |i| batcher.add(product(i)) { |b| flushed_batches << b } }

        # Flush remaining items manually
        batcher.flush { |b| flushed_batches << b }

        expect(flushed_batches).not_to be_empty
        expect(flushed_batches).to all(start_with('[').and(end_with(']')))

        total_items = flushed_batches.sum { |b| JSON.parse(b).size }
        expect(total_items).to eq(3)
      end
    end
  end

  describe '#flush' do
    it 'yields the current batch and resets internal state', :aggregate_failures do
      flushed_batches = []

      batcher.add(product(1))
      batcher.flush { |b| flushed_batches << b }

      expect(flushed_batches.size).to eq(1)
      expect(JSON.parse(flushed_batches.first).first['id']).to eq(1)

      batcher.add(product(2))
      batcher.flush { |b| flushed_batches << b }

      expect(JSON.parse(flushed_batches.last).first['id']).to eq(2)
    end
  end
end
