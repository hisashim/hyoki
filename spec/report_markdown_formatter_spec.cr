require "./spec_helper"

describe "Hyoki" do
  describe "Report::MarkdownFormatter" do
    describe "#format" do
      it "returns report on variants in Markdown format" do
        input = <<-EOS
          流れよわが涙、と`警官`は言った。
          そういうことがあるのだという。
          EOS
        report = variants_of(input)
        Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
          * イウ: 言う (1) | いう (1)
            - `` `警官`は言った。 ``
            - `あるのだという。`
          EOS
      end

      it "returns report on heteronyms in Markdown format" do
        input = <<-EOS
          区切り方がわかりません。区切りかたがわかりません。
          その方がいいでしょう。そのほうがいいでしょう。
          EOS
        report = heteronyms_of(input)
        Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
          * 方: カタ (1) | ホウ (1)
            - `区切り方がわかりま`
            - `その方がいいでし`
          EOS
      end

      context "input is from multiple named sources" do
        it "shows corresponding source names" do
          sources = <<-EOS.lines(chomp: false)
            流れよわが涙、と警官は言った。
            そういうことがあるのだという。
            言われてみればそのとおりだ。
            EOS
          input = sources.map_with_index { |s, i| {"f#{i + 1}.txt", s} }
          report = variants_of(input)
          Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
            * イウ: 言う (2) | いう (1)
              - f1.txt: `、と警官は言った。`
              - f2.txt: `あるのだという。`
              - f3.txt: `言われてみれば`
            EOS
        end
      end

      context "input is from non-file stream (e.g. ARGF, STDIN)" do
        it "omits source file names" do
          input = <<-EOS
            流れよわが涙、と警官は言った。
            そういうことがあるのだという。
            言われてみればそのとおりだ。
            EOS
          report = variants_of(input)
          Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
            * イウ: 言う (2) | いう (1)
              - `、と警官は言った。`
              - `あるのだという。`
              - `言われてみれば`
            EOS
        end
      end
    end
  end
end
