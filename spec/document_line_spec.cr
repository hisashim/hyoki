require "spec"
require "../src/hyoki/document/line"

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

        it "keeps the name of the source" do
          tempfile = File.tempfile("f", ".txt", &.print("F\n"))
          file = File.open(tempfile.path)
          tokenizer = Hyoki::Tokenizer.new
          lines = Hyoki::Document::Line.split_into_lines(file.gets_to_end, tokenizer, source_io: file)
          file.close
          tempfile.delete
          lines.map(&.source_name).should eq [tempfile.path]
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

      describe "#morphemes" do
        it "returns morphemes" do
          input = <<-EOS
            わかりません。
            EOS
          tokenizer = Hyoki::Tokenizer.new
          line = Hyoki::Document::Line.new(input, 0, tokenizer)
          line.morphemes.map(&.surface)
            .should eq ["わかり", "ませ", "ん", "。"]
        end
      end
    end
  end
end
