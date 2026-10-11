require "colorize"
require "./document/line"
require "./report"

module Hyoki
  struct Document
    ASCII_WORD_REGEX =
      /\A[[:ascii:]]+\z/
    TSV_ESCAPE =
      {"\n" => "\\n", "\t" => "\\t", "\r" => "\\r", "\\" => "\\\\"}
    TSV_ESCAPE_REGEX =
      Regex.new(TSV_ESCAPE.keys.map { |k| "(?:#{Regex.escape(k)})" }.join("|"))
    TSV_HEADER_VARIANTS =
      ["lexical form yomi", "source", "line", "character", "lexical form",
       "surface", "excerpt"].join("\t")
    TSV_HEADER_HETERONYMS =
      ["surface", "source", "line", "character", "yomi", "surface",
       "excerpt"].join("\t")

    # TODO: Remove these aliases once callers use Report::* directly.
    alias ReportType = Report::Type
    alias SortOrder = Report::SortOrder

    enum ReportFormat
      Text
      Markdown
      TSV
    end

    struct Highlighter
      def apply(str : String)
        str.colorize.toggle(true).bold.underline.reverse
      end
    end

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
        source_ios.reduce([] of Line) do |lines, source_io|
          current_source_lines =
            source_io.gets_to_end.scan(Line::LINE_REGEX).map do |md|
              md[0]
            end.map_with_index do |str, i|
              Line.new(str, i, @parser, source_io: source_io)
            end
          lines.concat(current_source_lines)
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

    private def build_items(morphemes_by_category, sort_order, &)
      items =
        morphemes_by_category.map do |category, morphemes|
          occurrences = morphemes.map { |m| Report::Occurrence.new(m, yield m) }
          Report::Item.new(category, occurrences)
        end

      case sort_order
      in SortOrder::Alphabetical then items.sort_by(&.category)
      in SortOrder::Appearance   then items
      end
    end

    private def item_heading(item)
      "* #{item.category}: " +
        item.occurrences.map(&.subcategory).tally.map do |h, count|
          "#{h} (#{count})"
        end.join(" | ")
    end

    # Returns a report on variants: words with same pronunciation and
    # different spelling, grouped by yomi of dictionary form.
    def variants(sort_order, exclude_ascii_only_items) : Report
      morphemes_by_lexical_form_yomi =
        @lines.flat_map(&.morphemes).group_by do |m|
          # Group morphemes by yomi of lexical form.
          #   * When surface and lexical form are the same, yomi of surface
          #     can be used as yomi of lexical form.
          #   * Otherwise (when surface differs from lexical form because of
          #     conjugation and such), we try to guess yomi of lexical form.
          #   * Kludge: For ASCII-only words, we use downcased surface as a
          #     substitute of yomi.
          surface = m.surface
          lexical_form = m.feature.lexical_form
          case
          when surface == lexical_form
            m.feature.yomi
          when ASCII_WORD_REGEX.match surface
            surface.downcase
          else
            Document.yomi(lexical_form, @yomi_parser)
          end
        end

      lexical_form_yomi_to_variants =
        morphemes_by_lexical_form_yomi.select do |_lfyomi, morphemes_of_same_lfyomi|
          morphemes_of_same_lfyomi.map do |m|
            dictionary_form(m)
          end.uniq!.size >= 2
        end

      # exclude ASCII-only items if specified such.
      if exclude_ascii_only_items == true
        lexical_form_yomi_to_variants.reject! do |key, _morphemes|
          ASCII_WORD_REGEX.match(key)
        end
      end

      items =
        build_items(lexical_form_yomi_to_variants, sort_order) do |m|
          dictionary_form(m) # subcategories by lexical form
        end
      Report.new(Report::Type::Variants, items)
    end

    # Returns a report on heteronyms: words with same spelling and different
    # pronunciation, grouped by surface expression.
    def heteronyms(sort_order, exclude_ascii_only_items) : Report
      morphemes_by_surface =
        @lines.flat_map(&.morphemes).group_by do |m|
          # group morphemes by surface expression
          m.surface
        end

      surface_to_heteronyms =
        morphemes_by_surface.select do |_surface, morphemes_of_same_surface|
          morphemes_of_same_surface.map(&.feature.yomi).uniq!.size >= 2
        end

      # exclude ASCII-only items if specified such.
      if exclude_ascii_only_items == true
        surface_to_heteronyms.reject! do |key, _morphemes|
          ASCII_WORD_REGEX.match(key)
        end
      end

      items =
        build_items(surface_to_heteronyms, sort_order) do |m|
          m.feature.yomi # subcategorize by yomi
        end
      Report.new(Report::Type::Heteronyms, items)
    end

    def excerpt(morpheme, context_length, highlighter : Highlighter? = nil)
      surface = morpheme.surface
      index = morpheme.index_in_source_string
      line_body = morpheme.line.body
      context_length_before, context_length_after =
        case context_length
        in Int32               then {context_length, context_length}
        in Tuple(Int32, Int32) then context_length
        end
      leftmost = index - context_length_before

      if highlighter
        prefix =
          if leftmost.negative?
            line_body[0, index]
          else
            line_body[leftmost, context_length_before]
          end
        body = surface
        suffix = line_body[(index + body.size), context_length_after]
        "#{prefix}#{highlighter.apply(body)}#{suffix}"
      else
        if leftmost.negative?
          line_body[0, (index + surface.size + context_length_after)]
        else
          line_body[leftmost, (context_length_before + surface.size + context_length_after)]
        end
      end
    end

    def items_to_text(report, excerpt_context_length, highlighter)
      report_items =
        report.items.map do |item|
          heading = item_heading(item)
          subitems =
            item.occurrences.map do |occurrence|
              m = occurrence.morpheme
              source_name = m.line.source_name
              line_number = m.line.index + 1
              character_number = m.index_in_source_string + 1
              subcategory = occurrence.subcategory
              excerpt = excerpt(m, excerpt_context_length, highlighter)
              "  - " +
                [source_name,
                 "L#{line_number}, C#{character_number}",
                 subcategory,
                 excerpt].compact.join("\t")
            end
          [heading, subitems.join("\n")].join("\n")
        end
      report_items.join("\n")
    end

    def markup_as_markdown_inline_code(string)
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

    def items_to_markdown(report, excerpt_context_length, highlighter)
      report_items =
        report.items.map do |item|
          heading = item_heading(item)
          subitems =
            item.occurrences.map do |occurrence|
              m = occurrence.morpheme
              source_name = m.line.source_name
              excerpt = excerpt(m, excerpt_context_length, highlighter)
              excerpt_md = "#{markup_as_markdown_inline_code(excerpt)}"
              "  - " + [source_name, excerpt_md].compact.join(": ")
            end
          [heading, subitems.join("\n")].join("\n")
        end
      report_items.join("\n")
    end

    def items_to_tsv(report, excerpt_context_length, highlighter, header)
      report_lines =
        report.items.map do |item|
          item.occurrences.map do |occurrence|
            m = occurrence.morpheme
            source_name = m.line.source_name
            line_number = m.line.index + 1
            character_number = m.index_in_source_string + 1
            subcategory = occurrence.subcategory
            excerpt = excerpt(m, excerpt_context_length, highlighter)
            [item.category, source_name, line_number, character_number, subcategory, m.surface, excerpt]
              .map(&.to_s.gsub(TSV_ESCAPE_REGEX, TSV_ESCAPE)).join("\t")
          end
        end
      [header, report_lines.flatten.join("\n")].join("\n")
    end

    def report_variants(format, excerpt_context_length, sort_order, highlighter, header, exclude_ascii_only_items)
      header ||= TSV_HEADER_VARIANTS
      report = variants(sort_order, exclude_ascii_only_items)
      case format
      in ReportFormat::Text
        items_to_text(report, excerpt_context_length, highlighter)
      in ReportFormat::Markdown
        items_to_markdown(report, excerpt_context_length, highlighter)
      in ReportFormat::TSV
        items_to_tsv(report, excerpt_context_length, highlighter, header: header)
      end
    end

    def report_heteronyms(format, excerpt_context_length, sort_order, highlighter, header, exclude_ascii_only_items)
      header ||= TSV_HEADER_HETERONYMS
      report = heteronyms(sort_order, exclude_ascii_only_items)
      case format
      in ReportFormat::Text
        items_to_text(report, excerpt_context_length, highlighter)
      in ReportFormat::Markdown
        items_to_markdown(report, excerpt_context_length, highlighter)
      in ReportFormat::TSV
        items_to_tsv(report, excerpt_context_length, highlighter, header: header)
      end
    end

    def report(type = ReportType::Variants, format = ReportFormat::Text,
               excerpt_context_length = 5, sort_order = SortOrder::Alphabetical,
               highlighter = nil, header = nil, exclude_ascii_only_items = false)
      case type
      in ReportType::Variants
        report_variants(format, excerpt_context_length, sort_order, highlighter, header, exclude_ascii_only_items)
      in ReportType::Heteronyms
        report_heteronyms(format, excerpt_context_length, sort_order, highlighter, header, exclude_ascii_only_items)
      end
    end
  end
end
