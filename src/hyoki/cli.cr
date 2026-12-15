require "option_parser"
require "./analysis"
require "./document"
require "./report"
require "./report/highlighter"
require "./tokenizer"
require "./version"

module Hyoki
  module CLI
    enum Highlight
      Auto
      Always
      Never
    end

    record Config,
      files : Array(String),
      report_type : Report::Type,
      report_format : Report::Format,
      highlight : Highlight,
      excerpt_context_length : Int32 | Tuple(Int32, Int32),
      sort_order : Report::SortOrder,
      exclude_ascii_only_items : Bool,
      pager : String?,
      mecab_dict_dir : String?,
      show_help : Bool,
      show_version : Bool do
      setter :files, :report_type, :report_format, :highlight, :excerpt_context_length,
        :sort_order, :exclude_ascii_only_items, :pager, :mecab_dict_dir, :show_help, :show_version
    end

    DEFAULT_CONFIG =
      Config.new(
        files: Array(String).new,
        report_type: Report::Type::Variants,
        report_format: Report::Format::Text,
        highlight: Highlight::Auto,
        excerpt_context_length: 5,
        sort_order: Report::SortOrder::Alphabetical,
        # Note: CLI excludes ASCII-only items by default, considering
        # typical usage scenario.
        exclude_ascii_only_items: true,
        pager: nil,
        mecab_dict_dir: nil,
        show_help: false,
        show_version: false
      )

    private def self.puts_or_print(string, output, tty)
      tty ? output.puts(string) : output.print(string)
    end

    private def self.puts_or_write_to_pager(string, pager, output, error, tty)
      if tty && pager && !pager.empty?
        cmd, *args = pager.split
        Process.run(cmd, args,
          input: IO::Memory.new(string), output: output, error: error)
      else
        output.puts string
      end
    end

    # Parses command line arguments and returns config and help message
    def self.parse(
      args : Array(String),
      env : Hash(String, String) = Hash(String, String).new,
    ) : {Config, String}
      c = DEFAULT_CONFIG.dup

      parser = OptionParser.new do |o|
        o.summary_width = 24

        o.banner = <<-EOS
          Hyoki helps finding variants in Japanese text

          Usage:
            #{PROGRAM_NAME} [OPTIONS]... [FILE]...

          Options:
          EOS

        o.on("--report-type=TYPE", <<-EOS.chomp) do |s|
          Choose report type
          (#{Report::Type.names.map(&.downcase).join("|")}) \
          (default: #{c.report_type.to_s.downcase})
          EOS
          c.report_type =
            case s
            when "variants"   then Report::Type::Variants
            when "heteronyms" then Report::Type::Heteronyms
            else                   raise "Invalid report type: #{s.inspect}"
            end
        end

        o.on("--report-format=FORMAT", <<-EOS.chomp) do |s|
          Choose report format
          (#{Report::Format.names.map(&.downcase).join("|")}) \
          (default: #{c.report_format.to_s.downcase})
          EOS
          c.report_format =
            case s
            when "text"     then Report::Format::Text
            when "markdown" then Report::Format::Markdown
            when "tsv"      then Report::Format::TSV
            else                 raise "Invalid report format: #{s.inspect}"
            end
        end

        o.on("--highlight=WHEN", <<-EOS.chomp) do |s|
          Enable/disable excerpt highlighting
          (#{Highlight.names.map(&.downcase).join("|")}) \
          (default: #{c.highlight.to_s.downcase})
          EOS
          c.highlight =
            case s
            when "auto"   then Highlight::Auto
            when "always" then Highlight::Always
            when "never"  then Highlight::Never
            else               raise "Invalid value for highlight: #{s.inspect}"
            end
        end

        o.on("--excerpt-context-length=N|N,M", <<-EOS.chomp) do |s|
          Set excerpt context length to N characters
          (or preceding N and succeeding M) \
          (default: #{c.excerpt_context_length})
          EOS
          c.excerpt_context_length =
            begin
              if s.includes? ","
                Tuple(Int32, Int32).from(s.split(",").map &.to_i)
              else
                s.to_i
              end
            rescue ex : ArgumentError
              raise "Invalid value for excerpt context length: #{ex.message}"
            end
        end

        o.on("--sort-order=HOW", <<-EOS.chomp) do |s|
          Specify how report items should be sorted
          (#{Report::SortOrder.names.map(&.downcase).join("|")}) \
          (default: #{c.sort_order.to_s.downcase})
          EOS
          c.sort_order =
            case s
            when "alphabetical" then Report::SortOrder::Alphabetical
            when "appearance"   then Report::SortOrder::Appearance
            else                     raise "Invalid value for sort_order: #{s.inspect}"
            end
        end

        o.on("--exclude-ascii-only-items=BOOL", <<-EOS.chomp) do |s|
          Exclude ASCII-only items in the output
          (true|false) (default: #{c.exclude_ascii_only_items})
          EOS
          c.exclude_ascii_only_items =
            case s
            when "true"  then true
            when "false" then false
            else              raise "Invalid value for exclude_ascii_only_items: #{s.inspect}"
            end
        end

        o.on("--pager=PAGER", <<-EOS.chomp) do |s|
          Specify pager
          (default: #{c.pager.to_s.inspect}; falls back to $HYOKI_PAGER or $PAGER)
          EOS
          c.pager = s if s && !s.empty?
        end

        o.on("--mecab-dict-dir=DIR", <<-EOS.chomp) do |s|
          Specify MeCab dictionary directory
          (e.g. /var/lib/mecab/dic/ipadic-utf8)
          EOS
          c.mecab_dict_dir =
            case
            when !(Dir.exists? s)          then raise "Directory not found: #{s.inspect}"
            when !(File::Info.readable? s) then raise "Directory not readable: #{s.inspect}"
            else                                s
            end
        end

        o.on("--help", "Show help message") { c.show_help = true }

        o.on("--version", "Show version") { c.show_version = true }
      end

      remaining_args = args.dup
      parser.parse(remaining_args)
      c.files = remaining_args

      c.pager =
        case
        when (s = c.pager) && !s.empty?             then s
        when (s = env["HYOKI_PAGER"]?) && !s.empty? then s
        when (s = env["PAGER"]?) && !s.empty?       then s
        end

      {c, parser.to_s}
    end

    # Runs CLI and returns exit status
    def self.run(
      args : Array(String) = ARGV,
      input : IO = STDIN,
      output : IO = STDOUT,
      error : IO = STDERR,
      env : Hash(String, String) = ENV.to_h,
      tty : Bool = output.tty?,
    ) : Int32
      c, help_message = parse(args, env)

      if c.show_help
        output.puts help_message
        return 0
      end

      if c.show_version
        puts_or_print Hyoki::VERSION, output, tty
        return 0
      end

      highlighter =
        case c.highlight
        in Highlight::Auto   then tty ? Report::Highlighter.new : nil
        in Highlight::Always then Report::Highlighter.new
        in Highlight::Never  then nil
        end

      tokenizer = Tokenizer.new(mecab_dict_dir: c.mecab_dict_dir)
      documents =
        if c.files.empty?
          # Input stream is named "-" after ARGF#path for now.
          [Document.parse(input.gets_to_end, tokenizer, "-")]
        else
          c.files.map { |path| File.open(path) { |f| Document.read(f, tokenizer) } }
        end

      report =
        case c.report_type
        in Report::Type::Variants
          Analysis.variants(documents, c.sort_order, c.exclude_ascii_only_items)
        in Report::Type::Heteronyms
          Analysis.heteronyms(documents, c.sort_order, c.exclude_ascii_only_items)
        end

      formatter =
        c.report_format.formatter(c.excerpt_context_length, highlighter)

      report_formatted = formatter.format(report)

      # FIXME: Avoid `Broken pipe (IO::Error)` when piped to a pager.
      # (See https://github.com/crystal-lang/crystal/issues/7810 .)
      if !report_formatted.empty?
        puts_or_write_to_pager(report_formatted, c.pager, output, error, tty)
      end

      0
    end
  end
end
