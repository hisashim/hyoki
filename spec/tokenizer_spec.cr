require "./spec_helper"

describe "Hyoki" do
  describe "Tokenizer" do
    describe "#nodes" do
      it "returns MeCab nodes of the string, without BOS/EOS nodes" do
        input = "わかりません。"
        expected = ["わかり", "ませ", "ん", "。"]
        Hyoki::Tokenizer.new.nodes(input).map(&.surface).should eq expected
      end
    end

    describe "#yomi" do
      it "returns yomi of the string" do
        Hyoki::Tokenizer.new.yomi("日本語").should eq "ニホンゴ"
      end
    end
  end
end
