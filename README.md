# Product Batcher

## Overview

**Product Batcher** is a Ruby application that **streams products from XML feeds**, processes them efficiently in memory, and **batches them into JSON arrays** to send to an external service, while ensuring that each batch respects a **maximum size of 5 MB**.

Key features:

* **Memory-efficient streaming:** processes XML `<item>` nodes one by one, without loading the entire feed into memory.
* **Automatic batching:** batches are emitted whenever adding a product would exceed the maximum byte size (default 5 MB).
* **Extensible XML parsing:** supports default fields (`id`, `title`, `description`) and custom fields via XPath.
* **Dependency injection:** allows replacing the batcher or external service for testing or customization.

---

## Table of Contents

* [Installation](#installation)
* [Usage](#usage)
* [Streaming & Batching](#streaming--batching)
* [Input Format](#input-format)
* [JSON Batch Format](#json-batch-format)
* [Project Structure](#project-structure)
* [Testing](#testing)
* [Implementation Notes](#implementation-notes)

---

## Installation

This project was developed and tested with **Ruby 3.2+**.

1. Clone the repository:

```bash
git clone git@github.com:fabiodallazen/product_batcher.git
cd product_batcher
```

2. Install dependencies (RSpec for testing):

```bash
bundle install
```

---

## Usage

Run the processor passing the XML feed file as argument:

```bash
ruby assignment.rb feed.xml
```

The program will:

1. Parse the XML feed incrementally.
2. Add each product to the batcher.
3. Send full batches to the external service.
4. Flush any remaining items after processing all products.

---

## Streaming & Batching

This project is designed for **large XML feeds** using streaming and batching.

### How it Works

1. **XML Streaming**

    * `XmlParser` uses `Nokogiri::XML::Reader` to read the feed node by node.
    * Only `<item>` nodes are processed, keeping memory usage low.

2. **Batching**

    * `Batcher` accumulates JSON items until the maximum batch size (default 5 MB) is reached.
    * When a batch is full, it is **yielded** to the caller.
    * Remaining items are flushed at the end.

3. **External Service**

    * Each JSON batch is sent to `ExternalService`.
    * In production, this simulates a call to a remote API.

### Example

```ruby
processor = ProductBatcher::Processor.new('feed.xml')
processor.run
```

* The processor handles streaming, batching, and sending automatically.
* No need to store all items in memory.

---

## Input Format

* XML feed with `<item>` nodes.
* Default fields extracted:

    * `<g:id>` or `<id>` → `id`
    * `<title>` → `title`
    * `<description>` → `description`
* Additional fields can be defined with `fields_to_extract`:

```ruby
fields_to_extract = {
  brand: ['.//g:brand', './/brand'],
  price: ['.//g:price']
}
parser = ProductBatcher::XmlParser.new('feed.xml', fields_to_extract: fields_to_extract)
```

---

## JSON Batch Format

Each batch is a JSON array:

```json
[
  {
    "id": "123",
    "title": "Product A",
    "description": "Example description",
    "brand": "Brand X"
  },
  {
    "id": "124",
    "title": "Product B",
    "description": "Another description",
    "brand": "Brand Y"
  }
]
```

* Each batch size is **strictly below the configured maximum bytes**.
* Each product is represented as a JSON object with extracted fields.

---

## Project Structure

```
.
├── lib
│   ├── product_batcher
│   │   ├── batcher.rb        # Handles JSON batching
│   │   ├── processor.rb      # Orchestrates parsing and sending
│   │   └── xml_parser.rb     # Streams and parses XML items
├── spec                     # RSpec tests
├── bin
│   └── run_processor.rb      # Example entry point for processing
├── Gemfile
└── README.md
```

---

## Testing

Run all tests with RSpec:

```bash
bundle exec rspec
```

* ExternalService calls are **mocked** in tests.
* Batch size limits and streaming parsing are fully tested.

---

## Implementation Notes

* **Streaming parsing** ensures that even very large XML feeds can be processed with low memory footprint.
* **Batching** guarantees that no batch exceeds the maximum byte size.
* **Dependency injection** for batcher and service allows:

    * Testing without an actual external service.
    * Using custom batching strategies or service adapters.
* **Extensible field extraction** enables adding new fields without changing parser logic.
* **Error handling:** unexpected errors are logged and terminate the program gracefully.
* **UTF-8 safety:** all XML is encoded to UTF-8 before parsing to avoid invalid character issues.
