require "spec"
require "../src/hyoki/document"

# summarize report as [{category, [subcategory, ...]}, ...]
private def summarize(report)
  report.items.map do |item|
    {item.category, item.occurrences.map(&.subcategory)}
  end
end

describe "Hyoki" do
  describe "Document" do
    describe ".yomi" do
      it "returns yomi of the string" do
        input = <<-EOS
          日本語
          EOS
        Hyoki::Document.yomi(input, Fucoidan::Fucoidan.new("-Oyomi")).should eq "ニホンゴ"
      end
    end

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

    describe "#variants" do
      it "returns report on variants" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        report.type.should eq Hyoki::Report::Type::Variants
        summarize(report).should eq [{"イウ", ["言う", "いう"]}]
        report.items.first.occurrences.map(&.morpheme.surface).should eq ["言っ", "いう"]
      end

      it "returns report sorted when sort_order is specified" do
        input = <<-EOS
          思考と試行。意思と意志。
          EOS
        doc = Hyoki::Document.new(input)
        summarize(doc.variants(sort_order: Hyoki::Report::SortOrder::Alphabetical))
          .should eq [{"イシ", ["意思", "意志"]}, {"シコウ", ["思考", "試行"]}]
        summarize(doc.variants(sort_order: Hyoki::Report::SortOrder::Appearance))
          .should eq [{"シコウ", ["思考", "試行"]}, {"イシ", ["意思", "意志"]}]
      end

      it "uses yomi of lexical form iff surface differs from lexical form" do
        input = <<-EOS
          区切り方のほう。区切りかたの方。
          云う。言った。
          EOS
        summarize(Hyoki::Document.new(input).variants).should eq [
          {"イウ", ["云う", "言う"]},
          {"カタ", ["方", "かた"]},
          {"ホウ", ["ほう", "方"]},
        ]
      end

      it "detects case variants of words in ASCII" do
        input = <<-EOS
          UNIXとUnix。
          EOS
        report = Hyoki::Document.new(input).variants
        summarize(report).should eq [{"unix", ["UNIX", "Unix"]}]
      end

      it "can not yet detect variants of ASCII words in general (FIXME)" do
        input = <<-EOS
          UNIXとUnix。Greyとgray。Colorとcolour。
          EOS
        report = Hyoki::Document.new(input).variants
        summarize(report).should eq [{"unix", ["UNIX", "Unix"]}]
      end

      it "excludes ASCII-only words if exclude_ascii_only_items is true" do
        input = <<-EOS
          UNIXとUnix。思考と試行。
          EOS
        report = Hyoki::Document.new(input).variants(exclude_ascii_only_items: true)
        summarize(report).should eq [{"シコウ", ["思考", "試行"]}]
      end
    end

    describe "#heteronyms" do
      it "returns report on heteronyms" do
        input = <<-EOS
          区切り方がわかりません。区切りかたがわかりません。
          その方がいいでしょう。そのほうがいいでしょう。
          EOS
        report = Hyoki::Document.new(input).heteronyms
        report.type.should eq Hyoki::Report::Type::Heteronyms
        summarize(report).should eq [{"方", ["カタ", "ホウ"]}]
      end
    end
  end
end
