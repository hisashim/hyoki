require "./morpheme"

module Hyoki
  # Result of analyzing a document: a list of items, each of which groups
  # morphemes under a category.
  struct Report
    enum Type
      Variants
      Heteronyms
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
