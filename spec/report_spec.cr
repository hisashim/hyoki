require "spec"
require "../src/hyoki/document"

describe "Hyoki" do
  describe "Report" do
    describe "Type" do
      it "has labels for category and subcategory" do
        Hyoki::Report::Type::Variants.category_label.should eq "lexical form yomi"
        Hyoki::Report::Type::Variants.subcategory_label.should eq "lexical form"
        Hyoki::Report::Type::Heteronyms.category_label.should eq "surface"
        Hyoki::Report::Type::Heteronyms.subcategory_label.should eq "yomi"
      end
    end

    describe "Format" do
      describe "#formatter" do
        it "returns formatter for the format" do
          Hyoki::Report::Format::Text.formatter
            .should be_a Hyoki::Report::TextFormatter
          Hyoki::Report::Format::Markdown.formatter
            .should be_a Hyoki::Report::MarkdownFormatter
          Hyoki::Report::Format::TSV.formatter
            .should be_a Hyoki::Report::TSVFormatter
        end
      end
    end
  end
end
