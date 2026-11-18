require "./spec_helper"

describe "Hyoki" do
  describe "Document" do
    describe ".new" do
      it "receives Array(IO) as its sources" do
        input = [IO::Memory.new("S1\n"), IO::Memory.new("S2")]
        lines = Hyoki::Document.new(input).lines
        lines.map { |l| [l.body, l.eol] }.should eq [["S1", "\n"], ["S2", nil]]
      end

      it "receives Array(File) as its sources" do
        tempfiles = [
          File.tempfile("f1", ".txt", &.print("F1\n")),
          File.tempfile("f2", ".txt", &.print("F2")),
        ]
        input = tempfiles.map { |f| File.open(f.path) }
        lines = Hyoki::Document.new(input).lines
        tempfiles.map &.delete
        lines.map { |l| [l.body, l.eol] }.should eq [["F1", "\n"], ["F2", nil]]
      end

      it "receives String as its source" do
        input = "Lipsum.\n"
        lines = Hyoki::Document.new(input).lines
        lines.map { |l| [l.body, l.eol] }.should eq [["Lipsum.", "\n"]]
      end
    end

    describe "#lines" do
      it "returns lines" do
        input = <<-EOS
          L1
          L2
          EOS
        lines = Hyoki::Document.new(input).lines
        lines.map { |l| [l.body, l.eol] }.should eq [["L1", "\n"], ["L2", nil]]
      end
    end
  end
end
