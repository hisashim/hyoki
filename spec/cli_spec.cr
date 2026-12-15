require "./spec_helper"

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
      tfname = File.tempname("hyoki", ".txt")
      begin
        File.write(tfname, "思考と試行")
        output, status = run_cli(args: [tfname])
        output.should eq <<-EOS
          * シコウ: 思考 (1) | 試行 (1)
            - #{tfname}\tL1, C1\t思考\t思考と試行
            - #{tfname}\tL1, C4\t試行\t思考と試行

          EOS
        status.should eq 0
      ensure
        File.delete?(tfname)
      end
    end

    it "reads the input from non-file IO" do
      output, status = run_cli(args: [] of String, input: "思考と試行")
      output.should contain "- -\tL1, C1\t思考"
      status.should eq 0
    end

    it "shows help message" do
      output, status = run_cli(args: ["--help"])
      output.should contain "Usage:"
      status.should eq 0
    end
  end
end
