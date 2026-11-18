require "./document"
require "./morpheme"
require "./report"

module Hyoki
  module Analysis
    extend self

    ASCII_WORD_REGEX = /\A[[:ascii:]]+\z/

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

    # Returns yomi of lexical form (see Morpheme#lexical_form_yomi).
    #   * Kludge: For ASCII-only words that differ from their lexical form
    #     (usually "*" for words unknown to MeCab), we use downcased surface
    #     as a substitute of yomi.
    private def lexical_form_yomi(morpheme)
      surface = morpheme.surface
      lexical_form = morpheme.feature.lexical_form

      if surface != lexical_form && ASCII_WORD_REGEX.match(surface)
        surface.downcase
      else
        morpheme.lexical_form_yomi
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
      documents,
      sort_order,
      exclude_ascii_only_items,
      grouped_by category : Morpheme -> String,
      differing_in subcategory : Morpheme -> String,
    )
      morphemes_by_category =
        documents.flat_map(&.morphemes).group_by(&category)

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

    # Returns a report on variants in the documents: words with same
    # pronunciation and different spelling, grouped by yomi of dictionary
    # form.
    def variants(
      documents : Array(Document),
      sort_order = Report::SortOrder::Alphabetical,
      exclude_ascii_only_items = false,
    ) : Report
      items =
        divergent_items(documents, sort_order, exclude_ascii_only_items,
          grouped_by: ->lexical_form_yomi(Morpheme),
          differing_in: ->dictionary_form(Morpheme))
      Report.new(Report::Type::Variants, items)
    end

    # Returns a report on heteronyms in the documents: words with same
    # spelling and different pronunciation, grouped by surface expression.
    def heteronyms(
      documents : Array(Document),
      sort_order = Report::SortOrder::Alphabetical,
      exclude_ascii_only_items = false,
    ) : Report
      items =
        divergent_items(documents, sort_order, exclude_ascii_only_items,
          grouped_by: ->(m : Morpheme) { m.surface },
          differing_in: ->(m : Morpheme) { m.feature.yomi })
      Report.new(Report::Type::Heteronyms, items)
    end
  end
end
