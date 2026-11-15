require "../tokenizer"
require "../morpheme"

module Hyoki
  struct Document
    struct Line
      LINE_REGEX =
        /([^\r\n]*?)(\r\n|\r|\n)|(.+)/

      @source_string : String
      @body : String
      @eol : String?
      @index : Int32
      @surface_indexes : Hash(String, Array(Int32))
      @tokenizer : Tokenizer
      @source_name : String?

      def self.split_into_lines(string, tokenizer, source_io = nil)
        string.scan(LINE_REGEX).map_with_index do |md, i|
          Line.new(md[0], i, tokenizer, source_io: source_io)
        end
      end

      def self.string_indexes(string, substring) : Array(Int32)
        # Use String#index in while loop instead of String#scan with a Regex
        # to avoid repetitive Regex compilations.
        indexes = [] of Int32
        offset = 0
        substring_size = substring.size
        while i = string.index(substring, offset)
          indexes << i
          offset = i + Math.max(substring_size, 1)
        end
        indexes
      end

      private def line_to_morphemes(line, tokenizer)
        raw_morphemes = tokenizer.nodes(line.body)
        return [] of Morpheme if raw_morphemes.empty?
        max_index = raw_morphemes.size - 1
        source_string = line.body
        raw_morphemes.map_with_index do |n, i|
          Morpheme.new(node: n,
            index: i,
            max_index: max_index,
            source_string: source_string,
            line: line)
        end
      end

      def initialize(source_string, index, tokenizer, source_io = nil)
        mds = source_string.scan(LINE_REGEX)
        raise <<-EOS if mds.size != 1
          LINE_REGEX failed to produce just 1 match (#{mds.inspect})
          EOS
        md = mds.first
        body, eol =
          case
          when md[3]? then {md[3], nil}
          when md[1]? then {md[1], md[2]}
          else             {md[1], md[2]}
          end
        @source_string = source_string
        @body = body
        @eol = eol
        @index = index
        @surface_indexes = Hash(String, Array(Int32)).new
        @tokenizer = tokenizer
        @source_name =
          if source_io.responds_to?(:path)
            source_io.path
          end
      end

      getter :body, :eol, :index, :source_name

      def morphemes
        line_to_morphemes(self, @tokenizer)
      end

      def surface_indexes(surface)
        if indexes = @surface_indexes[surface]?
          indexes
        else
          @surface_indexes[surface] = Line.string_indexes(@source_string, surface)
        end
      end
    end
  end
end
