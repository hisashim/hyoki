require "spec"
require "../src/hyoki/document"

describe "Hyoki" do
  describe "Report::MarkdownFormatter" do
    describe "#format" do
      it "returns report on variants in Markdown format" do
        input = <<-EOS
          流れよわが涙、と`警官`は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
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
        report = Hyoki::Document.new(input).heteronyms
        Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
          * 方: カタ (1) | ホウ (1)
            - `区切り方がわかりま`
            - `その方がいいでし`
          EOS
      end

      context "input is from multiple files" do
        it "shows corresponding source file names" do
          sources = <<-EOS.lines(chomp: false)
            流れよわが涙、と警官は言った。
            そういうことがあるのだという。
            言われてみればそのとおりだ。
            EOS
          files = sources.map { |s| File.tempfile(&.print(s)) }
            .map { |f| File.open(f.path) }
          report = Hyoki::Document.new(files).variants
          Hyoki::Report::MarkdownFormatter.new.format(report).should eq <<-EOS.chomp
            * イウ: 言う (2) | いう (1)
              - #{files[0].path}: `、と警官は言った。`
              - #{files[1].path}: `あるのだという。`
              - #{files[2].path}: `言われてみれば`
            EOS
          files.each &.delete
        end
      end

      context "input is from non-file stream (e.g. ARGF, STDIN)" do
        it "omits source file names" do
          input = <<-EOS
            流れよわが涙、と警官は言った。
            そういうことがあるのだという。
            言われてみればそのとおりだ。
            EOS
          report = Hyoki::Document.new(input).variants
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
