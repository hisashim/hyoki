require "../morpheme"

module Hyoki
  struct Document
    struct Line
      LINE_REGEX =
        /(?<body>[^\r\n]*?)(?<eol>\r\n|\r|\n)|(?<body_noeol>.+)/

      @body : String
      @eol : String?
      @morphemes : Array(Morpheme)
      @index : Int32

      def initialize(@body, @eol, @morphemes, @index)
      end

      getter :body, :eol, :morphemes, :index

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
      private def self.guess_column(surface_indexes, line_length, morpheme_index, max_morpheme_index)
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

      private def self.parse_morphemes(body, line_index, tokenizer, source_name)
        nodes = tokenizer.nodes(body)
        max_morpheme_index = nodes.size - 1
        surface_to_indexes =
          Hash(String, Array(Int32)).new do |h, surface|
            h[surface] = string_indexes(body, surface)
          end
        nodes.map_with_index do |n, i|
          column =
            guess_column(
              surface_indexes: surface_to_indexes[n.surface],
              line_length: body.size,
              morpheme_index: i,
              max_morpheme_index: max_morpheme_index,
            )
          location =
            Morpheme::Location.new(source_name, line_index, body, column)
          Morpheme.from_node(node: n, index: i, location: location) do |lf|
            tokenizer.yomi(lf)
          end
        end
      end

      def self.parse(string, line_index, tokenizer, source_name = nil) : Line
        mds = string.scan(LINE_REGEX)
        raise <<-EOS if mds.size != 1
          LINE_REGEX failed to produce just 1 match (#{mds.inspect})
          EOS
        md = mds.first
        body, eol =
          if md["eol"]?
            {md["body"], md["eol"]}
          else
            {md["body_noeol"], nil}
          end
        morphemes = parse_morphemes(body, line_index, tokenizer, source_name)
        new(body: body, eol: eol, morphemes: morphemes, index: line_index)
      end

      def self.split_into_lines(string, tokenizer, source_name = nil) : Array(Line)
        string.scan(LINE_REGEX).map_with_index do |md, line_index|
          parse(md.to_s, line_index, tokenizer, source_name)
        end
      end
    end
  end
end
