require "./spec_helper"

# summarize report as [{category, [subcategory, ...]}, ...]
private def summarize(report)
  report.items.map do |item|
    {item.category, item.occurrences.map(&.subcategory)}
  end
end

describe "Hyoki" do
  describe "Analysis" do
    describe ".variants" do
      it "returns report on variants" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = variants_of(input)
        report.type.should eq Hyoki::Report::Type::Variants
        summarize(report).should eq [{"イウ", ["言う", "いう"]}]
        report.items.first.occurrences.map(&.morpheme.surface).should eq ["言っ", "いう"]
      end

      it "returns report sorted when sort_order is specified" do
        input = <<-EOS
          思考と試行。意思と意志。
          EOS
        summarize(variants_of(input, sort_order: Hyoki::Report::SortOrder::Alphabetical))
          .should eq [{"イシ", ["意思", "意志"]}, {"シコウ", ["思考", "試行"]}]
        summarize(variants_of(input, sort_order: Hyoki::Report::SortOrder::Appearance))
          .should eq [{"シコウ", ["思考", "試行"]}, {"イシ", ["意思", "意志"]}]
      end

      it "uses yomi of lexical form iff surface differs from lexical form" do
        input = <<-EOS
          区切り方のほう。区切りかたの方。
          云う。言った。
          EOS
        summarize(variants_of(input)).should eq [
          {"イウ", ["云う", "言う"]},
          {"カタ", ["方", "かた"]},
          {"ホウ", ["ほう", "方"]},
        ]
      end

      it "detects case variants of words in ASCII" do
        input = <<-EOS
          UNIXとUnix。
          EOS
        report = variants_of(input)
        summarize(report).should eq [{"unix", ["UNIX", "Unix"]}]
      end

      it "can not yet detect variants of ASCII words in general (FIXME)" do
        input = <<-EOS
          UNIXとUnix。Greyとgray。Colorとcolour。
          EOS
        report = variants_of(input)
        summarize(report).should eq [{"unix", ["UNIX", "Unix"]}]
      end

      it "excludes ASCII-only words if exclude_ascii_only_items is true" do
        input = <<-EOS
          UNIXとUnix。思考と試行。
          EOS
        report = variants_of(input, exclude_ascii_only_items: true)
        summarize(report).should eq [{"シコウ", ["思考", "試行"]}]
      end

      it "finds variants across documents" do
        tokenizer = Hyoki::Tokenizer.new
        documents = [
          Hyoki::Document.parse("思考と", tokenizer, "f1.txt"),
          Hyoki::Document.parse("試行。", tokenizer, "f2.txt"),
        ]
        report = Hyoki::Analysis.variants(documents)
        summarize(report).should eq [{"シコウ", ["思考", "試行"]}]
        report.items.first.occurrences.map(&.morpheme.location.source_name)
          .should eq ["f1.txt", "f2.txt"]
      end
    end

    describe ".heteronyms" do
      it "returns report on heteronyms" do
        input = <<-EOS
          区切り方がわかりません。区切りかたがわかりません。
          その方がいいでしょう。そのほうがいいでしょう。
          EOS
        report = heteronyms_of(input)
        report.type.should eq Hyoki::Report::Type::Heteronyms
        summarize(report).should eq [{"方", ["カタ", "ホウ"]}]
      end
    end
  end
end
