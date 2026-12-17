# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

# NZ individual income tax calculator: core logic.
#
# This is a plain Ruby class with no Rails dependencies, so it is easy to test
# and easy to reuse (in a controller, an API endpoint or a console session).
#
# How NZ income tax works (progressive tax):
#   Income is split into bands. Each rate applies only to the part of income
#   inside its band. For example, someone earning $35,000 pays 10.5% on their
#   first $15,600 and 17.5% on the remaining $19,400. They do NOT pay 17.5%
#   on all $35,000.
#
# Usage:
#   result = TaxCalculator.calculate(35_000)
#   result.total_tax # => 0.5033e4 (BigDecimal 5033.00)
class TaxCalculator
  # Tax brackets for individuals, as given in the brief (IRD rates).
  #
  # TO UPDATE RATES, EDIT ONLY THIS LIST.
  #   - up_to: the top of the band in dollars. Use nil for the last band ("and over").
  #   - rate:  the percentage rate for every dollar inside the band.
  # Bands must be in ascending order, and the last band must have up_to: nil.
  # Values are BigDecimal so the money maths is exact.
  BRACKETS = [
    { up_to: BigDecimal("15600"),  rate: BigDecimal("10.5") },
    { up_to: BigDecimal("53500"),  rate: BigDecimal("17.5") },
    { up_to: BigDecimal("78100"),  rate: BigDecimal("30") },
    { up_to: BigDecimal("180000"), rate: BigDecimal("33") },
    { up_to: nil,                  rate: BigDecimal("39") }
  ].freeze

  # A sanity limit so a typo (an extra few zeros) gets a clear message.
  MAX_INCOME = 1_000_000_000.to_d

  # One row of the band-by-band breakdown shown to users.
  Band = Data.define(:from, :to, :rate, :income_in_band, :tax_in_band)

  # Everything the page needs to show. Money values are BigDecimal, so they
  # are exact (no floating-point surprises like 0.1 + 0.2 = 0.30000000000000004).
  Result = Data.define(:income, :total_tax, :take_home, :effective_rate, :marginal_rate, :bands)

  # Raised when calculate is given something that isn't a valid income.
  class InvalidIncome < ArgumentError; end

  # Calculates tax for an annual income in dollars.
  # Accepts an Integer, BigDecimal or numeric String (e.g. "35000.50").
  #
  # Tax is worked out exactly for each band, added up, and rounded to the
  # nearest cent once at the end (half a cent rounds up).
  def self.calculate(income)
    income = to_decimal(income)
    raise InvalidIncome, "Income must be 0 or more" if income.negative?
    raise InvalidIncome, "Income must be $1,000,000,000 or less" if income > MAX_INCOME

    income = income.round(2) # work to the cent
    band_start = 0.to_d
    marginal_rate = BRACKETS.first[:rate]

    bands = BRACKETS.map do |bracket|
      band_end = bracket[:up_to] || income # last band has no top
      # How much of this person's income falls inside this band.
      income_in_band = [[income, band_end].min - band_start, 0].max
      exact_tax = income_in_band * bracket[:rate] / 100
      marginal_rate = bracket[:rate] if income_in_band.positive?

      band = Band.new(from: band_start, to: bracket[:up_to], rate: bracket[:rate],
                      income_in_band: income_in_band, tax_in_band: exact_tax)
      band_start = band_end if bracket[:up_to]
      band
    end

    total_tax = bands.sum(0.to_d, &:tax_in_band).round(2, half: :up)

    Result.new(
      income: income,
      total_tax: total_tax,
      take_home: income - total_tax,
      effective_rate: income.zero? ? 0.to_d : (total_tax / income * 100).round(2, half: :up),
      marginal_rate: marginal_rate,
      bands: bands.map { |b| b.with(tax_in_band: b.tax_in_band.round(2, half: :up)) }
    )
  end

  # Turns what a person typed into an income, or explains what's wrong in
  # plain English. Accepts common ways of writing money: "35000", "$35,000",
  # " 35,000.50 ".
  #
  # Returns [income (BigDecimal), nil] on success, or [nil, error message].
  def self.parse_income(text)
    cleaned = text.to_s.strip.delete_prefix("$").delete(",").strip

    return [nil, "Enter an annual income, for example 65000."] if cleaned.empty?
    return [nil, "Income can’t be negative. Enter 0 or more."] if cleaned.start_with?("-")
    # Digits, optionally followed by a decimal point and up to 2 digits for cents.
    unless cleaned.match?(/\A\d+(\.\d{1,2})?\z/)
      return [nil, "Use numbers only, with up to 2 decimal places, for example 65000 or 65,000.50."]
    end

    income = cleaned.to_d
    return [nil, "Enter an income of $1,000,000,000 or less."] if income > MAX_INCOME

    [income, nil]
  end

  # Turns calculate's input into a BigDecimal, so the maths uses one exact type.
  # Accepts an Integer, BigDecimal or numeric String (e.g. "35000.50").
  #
  # Raises InvalidIncome for anything else, including floats (which can carry
  # rounding errors into money) and nil. The web page already cleans input with
  # parse_income, so this mainly protects direct calls (specs, the console).
  def self.to_decimal(value)
    case value
    when BigDecimal then value
    when Integer then value.to_d
    when String
      raise InvalidIncome, "Income must be a number" unless value.strip.match?(/\A-?\d+(\.\d+)?\z/)
      value.to_d
    else
      raise InvalidIncome, "Income must be a number"
    end
  end
  private_class_method :to_decimal
end
