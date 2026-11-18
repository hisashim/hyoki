require "./highlighter"

module Hyoki
  struct Report
    # Base of formatters, which render a Report as a string.
    abstract struct Formatter
      alias ContextLength = Int32 | Tuple(Int32, Int32)

      @excerpt_context_length : ContextLength
      @highlighter : Highlighter?

      def initialize(@excerpt_context_length = 5, @highlighter = nil)
      end

      abstract def format(report : Report, io : IO) : Nil

      def format(report) : String
        String.build { |io| format(report, io) }
      end

      def excerpt(morpheme)
        surface = morpheme.surface
        column = morpheme.location.column
        line_body = morpheme.location.line_body
        context_length_before, context_length_after =
          case length = @excerpt_context_length
          in Int32               then {length, length}
          in Tuple(Int32, Int32) then length
          end
        leftmost = column - context_length_before

        if highlighter = @highlighter
          prefix =
            if leftmost.negative?
              line_body[0, column]
            else
              line_body[leftmost, context_length_before]
            end
          body = surface
          suffix = line_body[(column + body.size), context_length_after]
          "#{prefix}#{highlighter.apply(body)}#{suffix}"
        else
          if leftmost.negative?
            line_body[0, (column + surface.size + context_length_after)]
          else
            line_body[leftmost, (context_length_before + surface.size + context_length_after)]
          end
        end
      end

      protected def heading(item)
        "* #{item.category}: " +
          item.occurrences.map(&.subcategory).tally.map do |h, count|
            "#{h} (#{count})"
          end.join(" | ")
      end
    end
  end
end
