require "./document/line"

module Hyoki
  struct Morpheme
    struct Feature
      @part_of_speech : String
      @part_of_speech_subcategory1 : String
      @part_of_speech_subcategory2 : String
      @part_of_speech_subcategory3 : String
      @conjugation : String
      @conjugation_form : String
      @lexical_form : String
      @yomi : String
      @pronunciation : String

      def initialize(feature_csv)
        values = feature_csv.split(",")
        if values.size < 9
          # pad values to avoid IndexError
          (9 - values.size).times { values << "*" }
        end
        @part_of_speech = values[0]
        @part_of_speech_subcategory1 = values[1]
        @part_of_speech_subcategory2 = values[2]
        @part_of_speech_subcategory3 = values[3]
        @conjugation = values[4]
        @conjugation_form = values[5]
        @lexical_form = values[6]
        @yomi = values[7]
        @pronunciation = values[8]
      end

      getter :part_of_speech, :part_of_speech_subcategory1,
        :part_of_speech_subcategory2, :part_of_speech_subcategory3,
        :conjugation, :conjugation_form, :lexical_form, :yomi,
        :pronunciation
    end

    @surface : String
    @feature : Feature
    @length : UInt16
    @rlength : UInt16
    @node_id : UInt32
    @rc_attr : UInt16
    @lc_attr : UInt16
    @posid : UInt16
    @char_type : UInt8
    @stat : UInt8
    @isbest : Bool
    @alpha : Float32
    @beta : Float32
    @prob : Float32
    @wcost : Int16
    @cost : Int64
    @index : Int32
    @max_index : Int32
    @source_string : String
    @line : Document::Line
    @lexical_form_yomi : String

    def initialize(node, @feature, @index, @max_index, @source_string, @line, @lexical_form_yomi)
      @surface = node.surface
      @length = node.length
      @rlength = node.rlength
      @node_id = node.id
      @rc_attr = node.rcAttr
      @lc_attr = node.lcAttr
      @posid = node.posid
      @char_type = node.char_type
      @stat = node.stat
      @isbest = node.isbest
      @alpha = node.alpha
      @beta = node.beta
      @prob = node.prob
      @wcost = node.wcost
      @cost = node.cost
    end

    getter :surface, :feature, :length, :rlength, :node_id, :rc_attr,
      :lc_attr, :posid, :char_type, :stat, :isbest, :alpha, :beta, :prob,
      :wcost, :cost, :index, :source_string, :line, :lexical_form_yomi

    # Makes a morpheme from a MeCab node.
    # Yomi of lexical form is determined as follows:
    #   * when surface and lexical form are the same, yomi of surface
    #     can be used as yomi of lexical form.
    #   * otherwise (when surface differs from lexical form because of
    #     conjugation and such), we use the value returned by the block.
    def self.from_node(node, index, max_index, source_string, line, & : String -> String) : Morpheme
      feature = Feature.new(node.feature)
      lexical_form = feature.lexical_form
      lexical_form_yomi =
        if node.surface == lexical_form
          feature.yomi
        else
          yield lexical_form
        end
      new(node, feature, index, max_index, source_string, line, lexical_form_yomi)
    end

    def index_in_source_string
      indexes = @line.surface_indexes(@surface)
      source_length = @source_string.size
      # Kludge: Add 0.01 to avoid divide-by-zero error
      index_proportions = indexes.map { |i| (i.to_f / source_length) + 0.01 }
      morpheme_index_proportion = (@index.to_f / @max_index) + 0.01
      index_candidates =
        indexes.zip(index_proportions).sort_by do |_i, i_proportion|
          (i_proportion / morpheme_index_proportion - 1.0).abs
        end
      index_candidates.first.first # best guess
    end
  end
end
