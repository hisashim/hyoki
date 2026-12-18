require "./spec_helper"

def cli_fixture(name)
  File.join(__DIR__, "fixtures", "cli", name)
end

def run_cli(args, input str = "", env = Hash(String, String).new, tty = false)
  input, output, error = IO::Memory.new(str), IO::Memory.new, IO::Memory.new
  status =
    Hyoki::CLI.run(args: args, input: input, output: output, error: error, env: env, tty: tty)
  {output.to_s, status}
end

describe "Hyoki::CLI" do
  describe ".parse" do
    it "returns the default config if no argument is given" do
      config, _help_message = Hyoki::CLI.parse([] of String)
      config.should eq Hyoki::CLI::DEFAULT_CONFIG
    end

    it "returns the parsed config if arguments are given" do
      config, _help_message = Hyoki::CLI.parse(["--report-type=heteronyms", "f1.txt", "f2.txt"])
      config.report_type.should eq Hyoki::Report::Type::Heteronyms
    end

    it "parses options and keeps the rest as files, with the arguments unmodified" do
      args = ["--report-format=markdown", "f1.txt", "f2.txt"]
      config, _help_message = Hyoki::CLI.parse(args)
      config.files.should eq ["f1.txt", "f2.txt"]
      args.should eq ["--report-format=markdown", "f1.txt", "f2.txt"]
    end

    it "prioritizes pager as: --pager, $HYOKI_PAGER, then $PAGER" do
      env1 = {"PAGER" => "more"}
      env2 = {"HYOKI_PAGER" => "less", "PAGER" => "more"}
      Hyoki::CLI.parse([] of String, env1).first.pager.should eq "more"
      Hyoki::CLI.parse([] of String, env2).first.pager.should eq "less"
      Hyoki::CLI.parse(["--pager=cat"], env1).first.pager.should eq "cat"
      Hyoki::CLI.parse(["--pager=cat"], env2).first.pager.should eq "cat"
    end

    it "raises on an invalid option value" do
      expect_raises(Exception, /Invalid report type:/) do
        Hyoki::CLI.parse(["--report-type=foo"])
      end
    end
  end

  describe ".run" do
    it "reads the input files, writes report, and returns exit status" do
      fname = cli_fixture("variants.txt")
      output, status = run_cli(args: [fname])
      output.should eq <<-EOS
        * シコウ: 思考 (1) | 試行 (1)
          - #{fname}\tL1, C1\t思考\t思考と試行
          - #{fname}\tL1, C4\t試行\t思考と試行

        EOS
      status.should eq 0
    end

    it "finds variants across multiple files" do
      fnames = ["variants_1.txt", "variants_2.txt"].map { |f| cli_fixture(f) }
      run_cli(args: fnames).first.should eq <<-EOS
        * シコウ: 志向 (1) | 指向 (1)
          - #{fnames[0]}\tL1, C1\t志向\t志向する。
          - #{fnames[1]}\tL1, C1\t指向\t指向する。

        EOS
    end

    it "passes options to analysis and formatter" do
      options = ["--report-type=heteronyms", "--report-format=tsv"]
      fname = cli_fixture("heteronyms.txt")
      run_cli(args: options + [fname]).first.should eq <<-EOS
        surface\tsource\tline\tcharacter\tyomi\tsurface\texcerpt
        方\t#{fname}\t1\t4\tカタ\t方\t区切り方がわかりま
        方\t#{fname}\t2\t3\tホウ\t方\tその方がいいでし

        EOS
    end

    it "excludes ASCII-only items by default" do
      fname = cli_fixture("ascii_only.txt")
      run_cli(args: [fname]).first.should be_empty
      run_cli(args: ["--exclude-ascii-only-items=false", fname]).first
        .should contain "* unix: UNIX (1) | Unix (1)"
    end

    it "writes nothing and returns 0 if nothing is found" do
      output, status = run_cli(args: [cli_fixture("no_variants.txt")])
      output.should be_empty
      status.should eq 0
    end

    context "with --highlight=auto (default)" do
      args = [cli_fixture("variants.txt")]
      it "highlights excerpts only if the output is a tty" do
        run_cli(args: args, tty: true).first.should contain "\e[1;4;7m思考\e[22;24;27m"
        run_cli(args: args, tty: false).first.should_not contain "\e["
      end
    end

    context "with --highlight=always" do
      args = ["--highlight=always", cli_fixture("variants.txt")]
      it "always highlights excerpts" do
        run_cli(args: args, tty: false).first.should contain "\e[1;4;7m思考\e[22;24;27m"
      end
    end

    # These specs require sed(1) in the test environment.
    context "with a pager" do
      args = ["--highlight=never", cli_fixture("variants.txt")]
      env = {"PAGER" => "sed s/^/>>/"}

      it "pipes the report to the pager if the output is a tty" do
        output, _status = run_cli(args: args, env: env, tty: true)
        output.should start_with ">>* シコウ"
        output.lines.all?(&.starts_with?(">>")).should be_true
      end

      it "writes the report directly if the output is not a tty" do
        run_cli(args: args, env: env, tty: false).first.should start_with "* シコウ"
      end
    end

    context "without a pager" do
      it "writes the report directly" do
        args = ["--highlight=never", cli_fixture("variants.txt")]
        run_cli(args: args, tty: true).first.should start_with "* シコウ"
      end
    end

    it "reads the input without a source name if no file is given" do
      output, status = run_cli(args: [] of String, input: "思考と試行")
      output.should eq <<-EOS
        * シコウ: 思考 (1) | 試行 (1)
          - L1, C1\t思考\t思考と試行
          - L1, C4\t試行\t思考と試行

        EOS
      status.should eq 0
    end

    it "shows help message" do
      output, status = run_cli(args: ["--help"])
      output.should contain "Usage:"
      status.should eq 0
    end

    it "shows version, with a newline only for a tty" do
      run_cli(args: ["--version"], tty: true).should eq({"#{Hyoki::VERSION}\n", 0})
      run_cli(args: ["--version"], tty: false).should eq({Hyoki::VERSION, 0})
    end
  end
end
