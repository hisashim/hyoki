require "./formatter"

module Hyoki
  struct Report
    struct MarkdownFormatter < Formatter
      def self.markup_as_inline_code(string)
        if string.match(/`/)
          if string.starts_with?("`") || string.ends_with?("`")
            "`` #{string} ``"
          else
            "``#{string}``"
          end
        else
          "`#{string}`"
        end
      end

      def format(report, io) : Nil
        report_items =
          report.items.map do |item|
            subitems =
              item.occurrences.map do |occurrence|
                m = occurrence.morpheme
                source_name = m.location.source_name
                excerpt_md = "#{MarkdownFormatter.markup_as_inline_code(excerpt(m))}"
                "  - " + [source_name, excerpt_md].compact.join(": ")
              end
            [heading(item), subitems.join("\n")].join("\n")
          end
        io << report_items.join("\n")
      end
    end
  end
end
