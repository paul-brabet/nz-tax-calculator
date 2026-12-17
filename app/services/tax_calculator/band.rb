class TaxCalculator
  # One row of the band-by-band breakdown shown to users.
  Band = Data.define(:from, :to, :rate, :income_in_band, :tax_in_band)
end
