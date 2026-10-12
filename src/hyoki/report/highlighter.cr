require "colorize"

module Hyoki
  struct Report
    struct Highlighter
      def apply(str : String)
        str.colorize.toggle(true).bold.underline.reverse
      end
    end
  end
end
