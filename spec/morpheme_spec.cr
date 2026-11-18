require "./spec_helper"

describe "Hyoki" do
  describe "Morpheme" do
    describe "#surface" do
      it "returns surface" do
        input = <<-EOS
          私の名前は中野です。
          EOS
        lines_of(input).first.morphemes.map(&.surface)
          .should eq ["私", "の", "名前", "は", "中野", "です", "。"]
      end
    end

    describe "#location" do
      it "returns the index and the body of the line to which the morpheme belongs" do
        input = <<-EOS
          L1
          L2
          EOS
        lines_of(input)[0].morphemes[0].location.line_index.should eq 0
        lines_of(input)[0].morphemes[0].location.line_body.should eq "L1"
        lines_of(input)[1].morphemes[0].location.line_index.should eq 1
        lines_of(input)[1].morphemes[0].location.line_body.should eq "L2"
      end
    end

    describe "#index" do
      it "returns the morpheme index" do
        input = <<-EOS
          L1M1 L1M2
          L2M1 L2M2
          EOS
        lines_of(input)[0].morphemes[0].index.should eq 0
        lines_of(input)[0].morphemes[1].index.should eq 1
        lines_of(input)[1].morphemes[0].index.should eq 0
        lines_of(input)[1].morphemes[1].index.should eq 1
      end
    end

    describe "Location" do
      describe "#column" do
        it "returns the index of the surface as a substring in the source text" do
          input = <<-EOS
            する・しない・する・しない・する・しない
            そういうことが あるのだという。
            EOS
          lines_of(input)[0].morphemes[0].location.column.should eq 0
          lines_of(input)[0].morphemes[5].location.column.should eq 7
          lines_of(input)[0].morphemes[10].location.column.should eq 14
          lines_of(input)[1].morphemes[0].location.column.should eq 0
          lines_of(input)[1].morphemes[4].location.column.should eq 10
          lines_of(input)[1].morphemes[8].location.column.should eq 15
        end

        it "works correctly for very long input" do
          input = " " + ("0あ1い2う3え4お5か6き7く8け9こ" * 50)
          lines_of(input)[0].morphemes[0].location.column.should eq 1
          lines_of(input)[0].morphemes[100].location.column.should eq 101
          lines_of(input)[0].morphemes[990].location.column.should eq 991
        end

        it "handles empty input without problems" do
          input = <<-EOS.chomp
            EOS
          lines_of(input).each do |l|
            l.morphemes.each do |m|
              substring_start = m.location.column
              substring_length = m.surface.size
              substring = l.body[substring_start, substring_length]
              substring.should eq m.surface
            end
          end
        end
      end
    end

    describe "#lexical_form_yomi" do
      it "returns yomi of the lexical form" do
        input = <<-EOS
          言った。いう。
          EOS
        morphemes = lines_of(input).first.morphemes
        morphemes[0].surface.should eq "言っ"
        morphemes[0].feature.yomi.should eq "イッ"
        morphemes[0].lexical_form_yomi.should eq "イウ"
        morphemes[3].surface.should eq "いう"
        morphemes[3].lexical_form_yomi.should eq "イウ"
      end
    end

    describe ".from_node" do
      it "makes a morpheme from a MeCab node, getting yomi from the block" do
        nodes = Hyoki::Tokenizer.new.nodes("言った。いう。")
        location =
          Hyoki::Morpheme::Location.new(
            source_name: nil,
            line_index: 0,
            line_body: "言った。いう。",
            column: 0
          )
        yomi_specified_in_block = [] of String
        morphemes =
          nodes.map_with_index do |n, i|
            Hyoki::Morpheme.from_node(node: n, index: i, location: location) do |lf|
              pseudo_yomi = "yomi from block (lf: #{lf})"
              yomi_specified_in_block << pseudo_yomi
              pseudo_yomi
            end
          end
        yomi_specified_in_block.should eq ["yomi from block (lf: 言う)"]
        morphemes.map(&.lexical_form_yomi)
          .should eq ["yomi from block (lf: 言う)", "タ", "。", "イウ", "。"]
      end
    end

    describe "Feature" do
      describe "#yomi" do
        it "returns yomi of the morpheme" do
          input = <<-EOS
            思考と試行。
            EOS
          morphemes = lines_of(input).first.morphemes
          morphemes[0].feature.yomi.should eq "シコウ"
          morphemes[2].feature.yomi.should eq "シコウ"
        end
      end

      describe "#lexical_form" do
        it "returns lexical form of the morpheme" do
          input = <<-EOS
            わかりません。
            EOS
          morphemes = lines_of(input).first.morphemes
          morphemes[0].feature.lexical_form.should eq "わかる"
          morphemes[1].feature.lexical_form.should eq "ます"
        end
      end
    end
  end
end
