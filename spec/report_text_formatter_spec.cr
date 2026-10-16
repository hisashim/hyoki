require "spec"
require "../src/hyoki/document"

describe "Hyoki" do
  describe "Report::TextFormatter" do
    describe "#format" do
      it "returns report on variants in text format" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TextFormatter.new.format(report).should eq <<-EOS.chomp
          * イウ: 言う (1) | いう (1)
            - L1, C12\t言う\t、と警官は言った。
            - L2, C13\tいう\tあるのだという。
          EOS
      end

      it "returns report with specified length of excerpt context" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TextFormatter.new(excerpt_context_length: 0).format(report)
          .should eq <<-EOS.chomp
            * イウ: 言う (1) | いう (1)
              - L1, C12\t言う\t言っ
              - L2, C13\tいう\tいう
            EOS
        Hyoki::Report::TextFormatter.new(excerpt_context_length: {3, 3}).format(report)
          .should eq <<-EOS.chomp
            * イウ: 言う (1) | いう (1)
              - L1, C12\t言う\t警官は言った。
              - L2, C13\tいう\tのだという。
            EOS
      end

      it "returns report with highlighting when highlighter is specified" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        hl = Hyoki::Report::Highlighter.new
        Hyoki::Report::TextFormatter.new(highlighter: hl).format(report).should eq <<-EOS.chomp
          * イウ: 言う (1) | いう (1)
            - L1, C12\t言う\t、と警官は\e[1;4;7m言っ\e[22;24;27mた。
            - L2, C13\tいう\tあるのだと\e[1;4;7mいう\e[22;24;27m。
          EOS
      end

      it "returns report on variants, without excerpt context if none" do
        input = <<-EOS
          志向
          思考
          指向
          施行
          試行
          EOS
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TextFormatter.new.format(report).should eq <<-EOS.chomp
          * シコウ: 志向 (1) | 思考 (1) | 指向 (1) | 施行 (1) | 試行 (1)
            - L1, C1\t志向\t志向
            - L2, C1\t思考\t思考
            - L3, C1\t指向\t指向
            - L4, C1\t施行\t施行
            - L5, C1\t試行\t試行
          EOS
      end

      it "returns report on heteronyms in text format" do
        input = <<-EOS
          区切り方がわかりません。区切りかたがわかりません。
          その方がいいでしょう。そのほうがいいでしょう。
          EOS
        report = Hyoki::Document.new(input).heteronyms
        Hyoki::Report::TextFormatter.new.format(report).should eq <<-EOS.chomp
          * 方: カタ (1) | ホウ (1)
            - L1, C4\tカタ\t区切り方がわかりま
            - L2, C3\tホウ\tその方がいいでし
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
          Hyoki::Report::TextFormatter.new.format(report).should eq <<-EOS.chomp
            * イウ: 言う (2) | いう (1)
              - #{files[0].path}\tL1, C12\t言う\t、と警官は言った。
              - #{files[1].path}\tL1, C13\tいう\tあるのだという。
              - #{files[2].path}\tL1, C1\t言う\t言われてみれば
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
          Hyoki::Report::TextFormatter.new.format(report).should eq <<-EOS.chomp
            * イウ: 言う (2) | いう (1)
              - L1, C12\t言う\t、と警官は言った。
              - L2, C13\tいう\tあるのだという。
              - L3, C1\t言う\t言われてみれば
            EOS
        end
      end
    end
  end
end
