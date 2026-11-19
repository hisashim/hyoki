require "spec"
require "../src/hyoki"

# Builders of test inputs, so that specs do not need to know how lines and
# reports are made from input text.

# returns documents of the input
def documents_of(input : String)
  tokenizer = Hyoki::Tokenizer.new
  [Hyoki::Document.parse(input, tokenizer)]
end

# returns documents of the input, given as {name, text} pairs
def documents_of(input : Array(Tuple(String, String)))
  tokenizer = Hyoki::Tokenizer.new
  input.map { |name, text| Hyoki::Document.parse(text, tokenizer, name) }
end

# returns lines of the input
def lines_of(input)
  documents_of(input).flat_map(&.lines)
end

# returns report on variants in the input
def variants_of(input, **options)
  Hyoki::Analysis.variants(documents_of(input), **options)
end

# returns report on heteronyms in the input
def heteronyms_of(input, **options)
  Hyoki::Analysis.heteronyms(documents_of(input), **options)
end
