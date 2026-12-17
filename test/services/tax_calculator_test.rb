require "test_helper"

# Tests for the tax maths and input handling (no web page involved).
class TaxCalculatorTest < ActiveSupport::TestCase
  def tax_for(income) = TaxCalculator.calculate(income).total_tax

  test "matches the test cases from the brief" do
    assert_equal BigDecimal("1050.00"),  tax_for(10_000)
    assert_equal BigDecimal("5033.00"),  tax_for(35_000)
    assert_equal BigDecimal("22877.50"), tax_for(100_000)
    assert_equal BigDecimal("64877.50"), tax_for(220_000)
  end

  test "each rate starts exactly where the previous band ends" do
    assert_equal BigDecimal("1638.00"),  tax_for(15_600)  # all at 10.5%
    assert_equal BigDecimal("1638.18"),  tax_for(15_601)  # + $1 at 17.5% = 17.5c, rounds up
    assert_equal BigDecimal("8270.50"),  tax_for(53_500)
    assert_equal BigDecimal("15650.50"), tax_for(78_100)
    assert_equal BigDecimal("49277.50"), tax_for(180_000)
    assert_equal BigDecimal("49277.89"), tax_for(180_001) # + $1 at 39%
  end

  test "zero income pays no tax" do
    result = TaxCalculator.calculate(0)
    assert_equal 0, result.total_tax
    assert_equal 0, result.take_home
    assert_equal 0, result.effective_rate
  end

  test "handles incomes with cents" do
    assert_equal BigDecimal("1050.05"), tax_for("10000.50") # 10,000.50 x 10.5% = 1,050.0525
  end

  test "marginal rate is the rate on the last dollar earned" do
    assert_equal BigDecimal("10.5"), TaxCalculator.calculate(15_600).marginal_rate
    assert_equal BigDecimal("17.5"), TaxCalculator.calculate(15_601).marginal_rate
    assert_equal BigDecimal("39"),   TaxCalculator.calculate(220_000).marginal_rate
  end

  test "summary figures are consistent" do
    result = TaxCalculator.calculate(100_000)
    assert_equal BigDecimal("77122.50"), result.take_home
    assert_equal BigDecimal("22.88"), result.effective_rate
    # Every dollar of income lands in exactly one band.
    assert_equal 100_000, result.bands.sum(&:income_in_band)
  end

  test "breakdown shows the tax for each band" do
    taxes = TaxCalculator.calculate(100_000).bands.map(&:tax_in_band)
    assert_equal %w[1638 6632.5 7380 7227 0].map { BigDecimal(_1) }, taxes
  end

  test "rejects values that aren't a valid income" do
    [ -1, nil, 12.5, "abc", "2000000000" ].each do |bad|
      assert_raises(TaxCalculator::InvalidIncome, "#{bad.inspect} should be rejected") do
        TaxCalculator.calculate(bad)
      end
    end
  end

  test "parse_income accepts the ways people usually type money" do
    assert_equal [ BigDecimal("35000"), nil ],   TaxCalculator.parse_income("35000")
    assert_equal [ BigDecimal("35000"), nil ],   TaxCalculator.parse_income("$35,000")
    assert_equal [ BigDecimal("35000.5"), nil ], TaxCalculator.parse_income("  35,000.50 ")
    assert_equal [ BigDecimal("0"), nil ],       TaxCalculator.parse_income("0")
  end

  test "parse_income gives a helpful error for bad input" do
    [ "", "   ", nil, "abc", "-500", "1.234", "1e5", "35k", "12." ].each do |bad|
      income, error = TaxCalculator.parse_income(bad)
      assert_nil income, "#{bad.inspect} should be rejected"
      assert_predicate error, :present?
    end
  end
end
