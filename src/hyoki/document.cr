require "./document/line"
require "./tokenizer"

module Hyoki
  struct Document
    getter name : String?
    getter lines : Array(Line)

    def initialize(@name, @lines)
    end

    # Parses the text into a Document.
    # Note: the name (e.g. a file path) is kept in the locations of the
    # morphemes.
    def self.parse(text : String, tokenizer : Tokenizer, name : String? = nil) : Document
      lines = Line.split_into_lines(text, tokenizer, name)
      new(name, lines)
    end

    # Reads the IO and parses the content into a Document, named after the
    # path of the IO if it has one (a file path), or unnamed if it has none
    # (STDIN, etc.).
    def self.read(io : IO, tokenizer : Tokenizer) : Document
      name = io.path if io.responds_to?(:path)
      parse(text: io.gets_to_end, tokenizer: tokenizer, name: name)
    end

    def morphemes : Array(Morpheme)
      @lines.flat_map(&.morphemes)
    end
  end
end
