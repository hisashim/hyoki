require "../tokenizer"
require "../morpheme"

module Hyoki
  struct Document
    struct Line
      LINE_REGEX =
        /([^\r\n]*?)(\r\n|\r|\n)|(.+)/

      @body : String
      @eol : String?
      @index : Int32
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

      # Guesses the column of a morpheme by choosing the one from its
      # surface indexes which is proportionally closest.
      def self.guess_column(surface_indexes, line_length, morpheme_index, max_morpheme_index)
        # Kludge: Add 0.01 to avoid divide-by-zero error
        surface_index_proportions =
          surface_indexes.map { |i| (i.to_f / line_length) + 0.01 }
        morpheme_index_proportion =
          (morpheme_index.to_f / max_morpheme_index) + 0.01
        index_candidates =
          surface_indexes.zip(surface_index_proportions).sort_by do |_s_i, s_i_proportion|
            (s_i_proportion / morpheme_index_proportion - 1.0).abs
          end
        index_candidates.first.first # best guess
      end

      private def line_to_morphemes(line, tokenizer)
        body = line.body
        nodes = tokenizer.nodes(body)
        max_morpheme_index = nodes.size - 1
        surface_to_indexes =
          Hash(String, Array(Int32)).new do |h, surface|
            h[surface] = Line.string_indexes(body, surface)
          end
        nodes.map_with_index do |n, i|
          column =
            Line.guess_column(
              surface_indexes: surface_to_indexes[n.surface],
              line_length: body.size,
              morpheme_index: i,
              max_morpheme_index: max_morpheme_index,
            )
          location =
            Morpheme::Location.new(line.source_name, line.index, body, column)
          Morpheme.from_node(node: n, index: i, location: location) do |lf|
            tokenizer.yomi(lf)
          end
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
        @body = body
        @eol = eol
        @index = index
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
    end
  end
end
