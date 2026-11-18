require "./spec_helper"

describe "Hyoki" do
  describe "Document" do
    describe "Line" do
      describe ".split_into_lines" do
        it "splits the string into lines, keeping their EOLs" do
          input = "L1\rL2\nL3\r\nL4"
          expected =
            [
              {0, "L1", "\r"},
              {1, "L2", "\n"},
              {2, "L3", "\r\n"},
              {3, "L4", nil},
            ]
          tokenizer = Hyoki::Tokenizer.new
          lines = Hyoki::Document::Line.split_into_lines(input, tokenizer)
          lines.map { |l| {l.index, l.body, l.eol} }.should eq expected
        end

        it "returns no lines for an empty string" do
          tokenizer = Hyoki::Tokenizer.new
          Hyoki::Document::Line.split_into_lines("", tokenizer).should be_empty
        end

        it "keeps the name of the source in the locations of morphemes" do
          tokenizer = Hyoki::Tokenizer.new
          lines = Hyoki::Document::Line.split_into_lines("F\n", tokenizer, "f.txt")
          lines.flat_map(&.morphemes).map(&.location.source_name).should eq ["f.txt"]
        end
      end

      describe ".string_indexes" do
        it "returns the indexes (start position) of all occurences of the substring" do
          input = <<-EOS
            する・しない・する・しない・する・しない
            EOS
          Hyoki::Document::Line.string_indexes(input, "する").should eq [0, 7, 14]
        end
      end

      describe ".parse" do
        it "parses a string and returns a line" do
          line =
            Hyoki::Document::Line.parse(
              string: "わかりません。\r\n",
              line_index: 99,
              tokenizer: Hyoki::Tokenizer.new,
            )
          {line.body, line.eol, line.index}
            .should eq({"わかりません。", "\r\n", 99})
          line.morphemes.map(&.surface)
            .should eq ["わかり", "ませ", "ん", "。"]
        end
      end
    end
  end
end
