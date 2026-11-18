require "./formatter"

module Hyoki
  struct Report
    struct TSVFormatter < Formatter
      ESCAPE =
        {
          "\n" => "\\n",
          "\t" => "\\t",
          "\r" => "\\r",
          "\\" => "\\\\",
        }
      ESCAPE_REGEX =
        Regex.new(ESCAPE.keys.map { |k| "(?:#{Regex.escape(k)})" }.join("|"))

      def self.header(type)
        [
          type.category_label,
          "source",
          "line",
          "character",
          type.subcategory_label,
          "surface",
          "excerpt",
        ]
          .join("\t")
      end

      def format(report, io) : Nil
        header = TSVFormatter.header(report.type)
        report_lines =
          report.items.flat_map do |item|
            item.occurrences.map do |occurrence|
              m = occurrence.morpheme
              source_name = m.location.source_name
              line_number = m.location.line_index + 1
              character_number = m.location.column + 1
              subcategory = occurrence.subcategory
              [
                item.category,
                source_name,
                line_number,
                character_number,
                subcategory,
                m.surface,
                excerpt(m),
              ]
                .map(&.to_s.gsub(ESCAPE_REGEX, ESCAPE)).join("\t")
            end
          end
        io << [header, report_lines.join("\n")].join("\n")
      end
    end
  end
end
