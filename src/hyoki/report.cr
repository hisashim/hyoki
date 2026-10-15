require "./morpheme"
require "./report/text_formatter"
require "./report/markdown_formatter"
require "./report/tsv_formatter"

module Hyoki
  # Result of analyzing a document: a list of items, each of which groups
  # morphemes under a category. How it is rendered as text depends on
  # formatters.
  struct Report
    enum Type
      Variants
      Heteronyms

      # Label for category (used in TSV header; see Item)
      def category_label
        case self
        in Variants   then "lexical form yomi"
        in Heteronyms then "surface"
        end
      end

      # Label for subcategory (used in TSV header; see Occurrence)
      def subcategory_label
        case self
        in Variants   then "lexical form"
        in Heteronyms then "yomi"
        end
      end
    end

    enum SortOrder
      Alphabetical
      Appearance
    end

    # An occurrence of a morpheme in the document, along with its
    # subcategory, i.e.:
    #   * variants: lexical form
    #   * heteronyms: yomi
    record Occurrence, morpheme : Morpheme, subcategory : String

    # Occurrences grouped under a category, i.e.:
    #   * variants: yomi of lexical form
    #   * heteronyms: surface
    # (Occurrences in an item differ in their subcategories.)
    record Item, category : String, occurrences : Array(Occurrence)

    getter type : Type
    getter items : Array(Item)

    def initialize(@type, @items)
    end
  end
end
