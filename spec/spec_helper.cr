require "spec"
require "../src/hyoki"

# Builders of test inputs, so that specs do not need to know how lines and
# reports are made from input text.

# returns lines of the input
def lines_of(input)
  Hyoki::Document.new(input).lines
end

# returns report on variants in the input
def variants_of(input, **options)
  Hyoki::Analysis.variants([Hyoki::Document.new(input)], **options)
end

# returns report on heteronyms in the input
def heteronyms_of(input, **options)
  Hyoki::Analysis.heteronyms([Hyoki::Document.new(input)], **options)
end
