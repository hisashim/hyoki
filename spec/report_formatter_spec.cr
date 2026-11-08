require "./spec_helper"

describe "Hyoki" do
  describe "Report::Formatter" do
    describe "#excerpt" do
      it "returns excerpt of the source, with or without highlighting" do
        input = <<-EOS
          流れよわが涙、と警官は言った。
          そういうことがあるのだという。
          EOS
        m = lines_of(input)[0].morphemes[5]
        hl = Hyoki::Report::Highlighter.new
        Hyoki::Report::TextFormatter.new(0, nil).excerpt(m).should eq "警官"
        Hyoki::Report::TextFormatter.new({1, 1}, hl).excerpt(m)
          .should eq "と\e[1;4;7m警官\e[22;24;27mは"
      end
    end
  end
end
