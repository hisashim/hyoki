require "./formatter"

module Hyoki
  struct Report
    struct TextFormatter < Formatter
      def format(report, io) : Nil
        report_items =
          report.items.map do |item|
            subitems =
              item.occurrences.map do |occurrence|
                m = occurrence.morpheme
                source_name = m.line.source_name
                line_number = m.line.index + 1
                character_number = m.index_in_source_string + 1
                "  - " +
                  [source_name,
                   "L#{line_number}, C#{character_number}",
                   occurrence.subcategory,
                   excerpt(m)].compact.join("\t")
              end
            [heading(item), subitems.join("\n")].join("\n")
          end
        io << report_items.join("\n")
      end
    end
  end
end
