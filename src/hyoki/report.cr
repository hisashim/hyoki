require "./morpheme"

module Hyoki
  # Result of analyzing a document.
  struct Report
    enum Type
      Variants
      Heteronyms
    end

    enum SortOrder
      Alphabetical
      Appearance
    end
  end
end
