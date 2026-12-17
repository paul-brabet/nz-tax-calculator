require "rails_helper"

# Specs for the tax maths and input handling (no web page involved).
RSpec.describe TaxCalculator do
  def tax_for(income) = described_class.calculate(income).total_tax

  describe ".calculate" do
    it "matches the test cases from the brief" do
      expect(tax_for(10_000)).to eq(BigDecimal("1050.00"))
      expect(tax_for(35_000)).to eq(BigDecimal("5033.00"))
      expect(tax_for(100_000)).to eq(BigDecimal("22877.50"))
      expect(tax_for(220_000)).to eq(BigDecimal("64877.50"))
    end

    it "starts each rate exactly where the previous band ends" do
      expect(tax_for(15_600)).to eq(BigDecimal("1638.00"))   # all at 10.5%
      expect(tax_for(15_601)).to eq(BigDecimal("1638.18"))   # + $1 at 17.5% = 17.5c, rounds up
      expect(tax_for(53_500)).to eq(BigDecimal("8270.50"))
      expect(tax_for(78_100)).to eq(BigDecimal("15650.50"))
      expect(tax_for(180_000)).to eq(BigDecimal("49277.50"))
      expect(tax_for(180_001)).to eq(BigDecimal("49277.89")) # + $1 at 39%
    end

    it "charges no tax on zero income" do
      result = described_class.calculate(0)

      expect(result.total_tax).to eq(0)
      expect(result.take_home).to eq(0)
      expect(result.effective_rate).to eq(0)
    end

    it "handles incomes with cents" do
      expect(tax_for("10000.50")).to eq(BigDecimal("1050.05")) # 10,000.50 x 10.5% = 1,050.0525
    end

    it "reports the marginal rate as the rate on the last dollar earned" do
      expect(described_class.calculate(15_600).marginal_rate).to eq(BigDecimal("10.5"))
      expect(described_class.calculate(15_601).marginal_rate).to eq(BigDecimal("17.5"))
      expect(described_class.calculate(220_000).marginal_rate).to eq(BigDecimal("39"))
    end

    it "returns consistent summary figures" do
      result = described_class.calculate(100_000)

      expect(result.take_home).to eq(BigDecimal("77122.50"))
      expect(result.effective_rate).to eq(BigDecimal("22.88"))
      # Every dollar of income lands in exactly one band.
      expect(result.bands.sum(&:income_in_band)).to eq(100_000)
    end

    it "shows the tax for each band" do
      taxes = described_class.calculate(100_000).bands.map(&:tax_in_band)

      expect(taxes).to eq(%w[1638 6632.5 7380 7227 0].map { BigDecimal(_1) })
    end

    it "rejects values that aren't a valid income" do
      [ -1, nil, 12.5, "abc", "2000000000" ].each do |bad|
        expect { described_class.calculate(bad) }
          .to raise_error(TaxCalculator::InvalidIncome), "#{bad.inspect} should be rejected"
      end
    end
  end

  describe ".parse_income" do
    it "accepts the ways people usually type money" do
      expect(described_class.parse_income("35000")).to eq([ BigDecimal("35000"), nil ])
      expect(described_class.parse_income("$35,000")).to eq([ BigDecimal("35000"), nil ])
      expect(described_class.parse_income("  35,000.50 ")).to eq([ BigDecimal("35000.5"), nil ])
      expect(described_class.parse_income("0")).to eq([ BigDecimal("0"), nil ])
    end

    it "gives a helpful error for bad input" do
      [ "", "   ", nil, "abc", "-500", "1.234", "1e5", "35k", "12." ].each do |bad|
        income, error = described_class.parse_income(bad)

        expect(income).to be_nil, "#{bad.inspect} should be rejected"
        expect(error).to be_present
      end
    end
  end
end
