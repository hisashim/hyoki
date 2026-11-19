require "./spec_helper"

describe "Hyoki" do
  describe "Document" do
    describe ".parse" do
      it "parses text" do
        input = <<-EOS
          L1
          L2
          EOS
        tokenizer = Hyoki::Tokenizer.new
        lines = Hyoki::Document.parse(input, tokenizer).lines
        lines.map { |l| {l.body, l.eol} }.should eq [{"L1", "\n"}, {"L2", nil}]
      end

      it "keeps the name in the document" do
        tokenizer = Hyoki::Tokenizer.new
        doc = Hyoki::Document.parse(text: "F1\n", tokenizer: tokenizer, name: "f1.txt")
        doc.name.should eq "f1.txt"
        doc.morphemes.map(&.location.source_name).should eq ["f1.txt", "f1.txt"]
      end
    end

    describe ".read" do
      it "reads an IO without a name and parses the content" do
        tokenizer = Hyoki::Tokenizer.new
        doc = Hyoki::Document.read(IO::Memory.new("L1\nL2"), tokenizer)
        doc.name.should be_nil
        doc.lines.map { |l| {l.body, l.eol} }.should eq [{"L1", "\n"}, {"L2", nil}]
      end

      it "reads a file, naming the document after its path" do
        tempfile = File.tempfile("f1", ".txt", &.print("L1\nL2"))
        begin
          tokenizer = Hyoki::Tokenizer.new
          doc =
            File.open(tempfile.path) do |input_file|
              Hyoki::Document.read(io: input_file, tokenizer: tokenizer)
            end
        ensure
          tempfile.delete
        end
        doc.name.should eq tempfile.path
        doc.lines.map { |l| {l.body, l.eol} }.should eq [{"L1", "\n"}, {"L2", nil}]
      end
    end

    describe "#lines" do
      it "returns lines" do
        input = <<-EOS
          L1
          L2
          EOS
        tokenizer = Hyoki::Tokenizer.new
        lines = Hyoki::Document.parse(input, tokenizer).lines
        lines.map { |l| {l.body, l.eol} }.should eq [{"L1", "\n"}, {"L2", nil}]
      end
    end

    describe "#morphemes" do
      it "returns morphemes" do
        input = <<-EOS
          L1
          L2
          EOS
        tokenizer = Hyoki::Tokenizer.new
        doc = Hyoki::Document.parse(input, tokenizer)
        doc.morphemes.map(&.surface).should eq ["L", "1", "L", "2"]
      end
    end
  end
end
