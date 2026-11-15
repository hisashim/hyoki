require "fucoidan"

module Hyoki
  class Tokenizer
    @parser : Fucoidan::Fucoidan
    @yomi_parser : Fucoidan::Fucoidan

    def initialize(mecab_dict_dir = nil)
      mecab_opts = [] of String
      mecab_opts << "--dicdir=#{mecab_dict_dir}" if mecab_dict_dir

      # Note: Avoid method chaining to Fucoidan constructor,
      # e.g. `Fucoidan::Fucoidan.new.enum_parse(...)`, as you may
      # encounter errors such as `Invalid memory access (signal 11)` or
      # `free(): invalid pointer` at runtime somehow.
      @parser = Fucoidan::Fucoidan.new(mecab_opts.join(" "))
      @yomi_parser = Fucoidan::Fucoidan.new((mecab_opts + ["-Oyomi"]).join(" "))
    end

    def nodes(string) : Array(Fucoidan::Node)
      @parser.enum_parse(string).to_a.reject! do |n|
        n.feature.starts_with? "BOS/EOS"
      end
    end

    def yomi(string) : String
      @yomi_parser.parse(string).chomp
    end
  end
end
