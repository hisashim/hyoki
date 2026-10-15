require "./text_formatter"
require "./markdown_formatter"
require "./tsv_formatter"

module Hyoki
  struct Report
    enum Format
      Text
      Markdown
      TSV

      def formatter(excerpt_context_length = 5, highlighter = nil)
        case self
        in Text
          TextFormatter.new(excerpt_context_length, highlighter)
        in Markdown
          MarkdownFormatter.new(excerpt_context_length, highlighter)
        in TSV
          TSVFormatter.new(excerpt_context_length, highlighter)
        end
      end
    end
  end
end
