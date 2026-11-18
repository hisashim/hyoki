require "./document/line"
require "./tokenizer"

module Hyoki
  struct Document
    @lines : Array(Line)

    def initialize(source_ios : Array(IO), mecab_dict_dir = nil)
      tokenizer = Tokenizer.new(mecab_dict_dir)
      @lines =
        source_ios.flat_map do |source_io|
          source_name = source_io.path if source_io.responds_to?(:path)
          Line.split_into_lines(source_io.gets_to_end, tokenizer, source_name)
        end
    end

    def initialize(string : String, mecab_dict_dir = nil)
      initialize([IO::Memory.new(string)], mecab_dict_dir)
    end

    getter :lines

    def morphemes : Array(Morpheme)
      @lines.flat_map(&.morphemes)
    end
  end
end
