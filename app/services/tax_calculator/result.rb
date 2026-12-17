class TaxCalculator
  # Everything the page needs to show. Money values are BigDecimal, so they
  # are exact (no floating-point surprises like 0.1 + 0.2 = 0.30000000000000004).
  Result = Data.define(:income, :total_tax, :take_home, :effective_rate, :marginal_rate, :bands)
end
