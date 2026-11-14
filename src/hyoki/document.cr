require "./document/line"
require "./report"

module Hyoki
  struct Document
    ASCII_WORD_REGEX = /\A[[:ascii:]]+\z/

    @lines : Array(Line)
    @parser : Fucoidan::Fucoidan
    @yomi_parser : Fucoidan::Fucoidan

    def self.yomi(string, yomi_parser)
      yomi_parser.parse(string).chomp
    end

    def initialize(source_ios : Array(IO), mecab_dict_dir = nil)
      mecab_opts = [] of String
      mecab_opts << "--dicdir=#{mecab_dict_dir}" if mecab_dict_dir
      @parser = Fucoidan::Fucoidan.new(mecab_opts.join(" "))
      @yomi_parser = Fucoidan::Fucoidan.new((mecab_opts + ["-Oyomi"]).join(" "))
      @lines =
        source_ios.flat_map do |source_io|
          Line.split_into_lines(source_io.gets_to_end, @parser, source_io)
        end
    end

    def initialize(string : String, mecab_dict_dir = nil)
      initialize([IO::Memory.new(string)], mecab_dict_dir)
    end

    getter :lines

    private def dictionary_form(morpheme)
      surface = morpheme.surface
      if ASCII_WORD_REGEX.match surface
        # Kludge: For ASCII-only words, use surface as a substitute of
        # lexical form.
        # TODO: Acquire dictionary forms of foreign words somehow.
        surface
      else
        morpheme.feature.lexical_form
      end
    end

    # Returns yomi of lexical form.
    #   * When surface and lexical form are the same, yomi of surface
    #     can be used as yomi of lexical form.
    #   * Otherwise (when surface differs from lexical form because of
    #     conjugation and such), we try to guess yomi of lexical form.
    #   * Kludge: For ASCII-only words, we use downcased surface as a
    #     substitute of yomi.
    private def lexical_form_yomi(morpheme)
      surface = morpheme.surface
      lexical_form = morpheme.feature.lexical_form
      case surface
      when lexical_form     then morpheme.feature.yomi
      when ASCII_WORD_REGEX then surface.downcase
      else                       Document.yomi(lexical_form, @yomi_parser)
      end
    end

    private def build_items(morphemes_by_category, sort_order, &)
      items =
        morphemes_by_category.map do |category, morphemes|
          occurrences = morphemes.map { |m| Report::Occurrence.new(m, yield m) }
          Report::Item.new(category, occurrences)
        end

      case sort_order
      in Report::SortOrder::Alphabetical then items.sort_by(&.category)
      in Report::SortOrder::Appearance   then items
      end
    end

    # Returns items that are the same in category but differ in subcategory.
    private def divergent_items(
      sort_order,
      exclude_ascii_only_items,
      grouped_by category : Morpheme -> String,
      differing_in subcategory : Morpheme -> String,
    )
      morphemes_by_category = @lines.flat_map(&.morphemes).group_by(&category)

      divergent_morphemes_by_category =
        morphemes_by_category.select do |_category, morphemes|
          morphemes.map(&subcategory).uniq.size >= 2
        end

      if exclude_ascii_only_items
        divergent_morphemes_by_category.reject! do |cat, _morphemes|
          ASCII_WORD_REGEX.match(cat)
        end
      end

      build_items(divergent_morphemes_by_category, sort_order, &subcategory)
    end

    # Returns a report on variants: words with same pronunciation and
    # different spelling, grouped by yomi of dictionary form.
    def variants(
      sort_order = Report::SortOrder::Alphabetical,
      exclude_ascii_only_items = false,
    ) : Report
      items =
        divergent_items(sort_order, exclude_ascii_only_items,
          grouped_by: ->lexical_form_yomi(Morpheme),
          differing_in: ->dictionary_form(Morpheme))
      Report.new(Report::Type::Variants, items)
    end

    # Returns a report on heteronyms: words with same spelling and different
    # pronunciation, grouped by surface expression.
    def heteronyms(
      sort_order = Report::SortOrder::Alphabetical,
      exclude_ascii_only_items = false,
    ) : Report
      items =
        divergent_items(sort_order, exclude_ascii_only_items,
          grouped_by: ->(m : Morpheme) { m.surface },
          differing_in: ->(m : Morpheme) { m.feature.yomi })
      Report.new(Report::Type::Heteronyms, items)
    end
  end
end
