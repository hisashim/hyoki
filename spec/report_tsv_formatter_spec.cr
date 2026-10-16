require "spec"
require "../src/hyoki/document"

describe "Hyoki" do
  describe "Report::TSVFormatter" do
    describe "#format" do
      it "returns report in TSV format" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
          lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
          イウ\t\t1\t12\t言う\t言っ\t、と警官は言った。
          イウ\t\t2\t13\tいう\tいう\tあるのだという。
          EOS
      end

      it "returns report with specified length of excerpt context" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TSVFormatter.new(excerpt_context_length: 0).format(report)
          .should eq <<-EOS.chomp
            lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
            イウ\t\t1\t12\t言う\t言っ\t言っ
            イウ\t\t2\t13\tいう\tいう\tいう
            EOS
        Hyoki::Report::TSVFormatter.new(excerpt_context_length: {3, 3}).format(report)
          .should eq <<-EOS.chomp
            lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
            イウ\t\t1\t12\t言う\t言っ\t警官は言った。
            イウ\t\t2\t13\tいう\tいう\tのだという。
            EOS
      end

      it "returns report with highlighting when highlighter is specified" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        report = Hyoki::Document.new(input).variants
        hl = Hyoki::Report::Highlighter.new
        Hyoki::Report::TSVFormatter.new(highlighter: hl).format(report).should eq <<-EOS.chomp
          lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
          イウ\t\t1\t12\t言う\t言っ\t、と警官は\e[1;4;7m言っ\e[22;24;27mた。
          イウ\t\t2\t13\tいう\tいう\tあるのだと\e[1;4;7mいう\e[22;24;27m。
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
        Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
          lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
          シコウ\t\t1\t1\t志向\t志向\t志向
          シコウ\t\t2\t1\t思考\t思考\t思考
          シコウ\t\t3\t1\t指向\t指向\t指向
          シコウ\t\t4\t1\t施行\t施行\t施行
          シコウ\t\t5\t1\t試行\t試行\t試行
          EOS
      end

      it "escapes special characters" do
        input = "思考\\と\t試行"
        report = Hyoki::Document.new(input).variants
        Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
          lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
          シコウ\t\t1\t1\t思考\t思考\t思考\\\\と\\t試行
          シコウ\t\t1\t6\t試行\t試行\t思考\\\\と\\t試行
          EOS
      end

      it "returns report on heteronyms in TSV format" do
        input = <<-EOS
          区切り方がわかりません。区切りかたがわかりません。
          その方がいいでしょう。そのほうがいいでしょう。
          EOS
        report = Hyoki::Document.new(input).heteronyms
        Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
          surface\tsource\tline\tcharacter\tyomi\tsurface\texcerpt
          方\t\t1\t4\tカタ\t方\t区切り方がわかりま
          方\t\t2\t3\tホウ\t方\tその方がいいでし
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
          Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
            lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
            イウ\t#{files[0].path}\t1\t12\t言う\t言っ\t、と警官は言った。
            イウ\t#{files[1].path}\t1\t13\tいう\tいう\tあるのだという。
            イウ\t#{files[2].path}\t1\t1\t言う\t言わ\t言われてみれば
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
          Hyoki::Report::TSVFormatter.new.format(report).should eq <<-EOS.chomp
            lexical form yomi\tsource\tline\tcharacter\tlexical form\tsurface\texcerpt
            イウ\t\t1\t12\t言う\t言っ\t、と警官は言った。
            イウ\t\t2\t13\tいう\tいう\tあるのだという。
            イウ\t\t3\t1\t言う\t言わ\t言われてみれば
            EOS
        end
      end
    end
  end
end
