# Formatting helpers for the calculator page, so the view stays readable.
module TaxEstimatesHelper
  # "$22,877.50"
  def nzd(amount)
    number_to_currency(amount, unit: "$", precision: 2)
  end

  # 10.5 -> "10.5%", 30 -> "30%", 22.88 -> "22.88%"
  def percent(rate)
    number_to_percentage(rate, precision: 2, strip_insignificant_zeros: true)
  end

  # Labels each band the way IRD writes them, e.g. "$15,601 – $53,500".
  def band_label(band)
    whole = ->(amount) { number_to_currency(amount, unit: "$", precision: 0) }

    if band.from.zero?
      "Up to #{whole.(band.to)}"
    elsif band.to.nil?
      "#{whole.(band.from + 1)} and over"
    else
      "#{whole.(band.from + 1)} – #{whole.(band.to)}"
    end
  end

  # Browser tab title. Screen readers read it out when the page loads, so it
  # carries the answer (or the error) without needing any JavaScript.
  def page_title(result:, error:)
    app_name = "NZ Income Tax Calculator"
    if error
      "Error: #{error} – #{app_name}"
    elsif result
      "Tax on #{nzd(result.income)}: #{nzd(result.total_tax)} – #{app_name}"
    else
      app_name
    end
  end
end
