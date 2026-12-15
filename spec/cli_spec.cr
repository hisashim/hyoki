require "./spec_helper"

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

    it "raises on an invalid option value" do
      expect_raises(Exception, /Invalid report type:/) do
        Hyoki::CLI.parse(["--report-type=foo"])
      end
    end
  end
end
