# NZ Income Tax Calculator

A small Ruby on Rails web app that estimates the income tax an individual pays in New Zealand.
It applies IRD's progressive tax rates band by band and shows the working, so team leads and
support staff can give an accurate figure *and* explain it to a customer.

![Calculator showing tax on $100,000](docs/screenshot.png)

## Using the calculator

1. Type a yearly income before tax, for example `65000`, `$65,000` or `65,000.50`.
2. Press **Enter** or **Calculate**.
3. The page shows:
   - **Income tax to pay**
   - **Take-home pay**: income minus tax
   - **Average tax rate**: the share of total income paid in tax
   - **Top tax rate**: the rate paid on each extra dollar earned (useful for "how much of my pay rise will I keep?")
   - **A band-by-band table** showing how much income falls in each band and the tax on it

To share a result, copy the web address (for example `http://localhost:3000/?income=65000`).
Anyone opening that link sees the same result.

## Running it

You need **Ruby 4.0** (see `.ruby-version`) and Bundler. No database is needed.

```bash
bundle install
bin/rails server
```

Then open <http://localhost:3000>.

### Running the tests

```bash
bundle exec rspec
```

The tests use RSpec. There are 17 examples. They cover the four test cases from the brief, the edges of every tax
band, $0, incomes with cents, invalid input, and the page itself (results, errors and
accessibility attributes).

## Updating the tax rates

All rates live in one list at the top of `app/services/tax_calculator.rb`:

```ruby
BRACKETS = [
  { up_to: BigDecimal("15600"),  rate: BigDecimal("10.5") },
  { up_to: BigDecimal("53500"),  rate: BigDecimal("17.5") },
  { up_to: BigDecimal("78100"),  rate: BigDecimal("30") },
  { up_to: BigDecimal("180000"), rate: BigDecimal("33") },
  { up_to: nil,                  rate: BigDecimal("39") }  # nil = "and over"
]
```

Change the numbers, update the expected values in `spec/services/tax_calculator_spec.rb`, and run
the tests. The page, the band labels and the breakdown table update automatically.

## Where the code lives

| File | What it does |
| --- | --- |
| `app/services/tax_calculator.rb` | All the tax maths and input checking. Plain Ruby, no Rails. |
| `app/controllers/tax_estimates_controller.rb` | Reads the income from the web address and calls the calculator. |
| `app/views/tax_estimates/show.html.erb` | The page: form, results and breakdown table. |
| `app/helpers/tax_estimates_helper.rb` | Formatting: dollars, percentages, band labels, page title. |
| `app/assets/stylesheets/application.css` | Styling. |
| `spec/` | RSpec specs for the calculator and the page. |

## Key design decisions

- **The tax logic is a plain Ruby class, kept apart from the web page.** It's easy to read, easy
  to test, and could be reused elsewhere (an API or a console session) without changes.
- **Money uses `BigDecimal`, not floats.** Floats can't represent many decimal amounts exactly
  (`0.1 + 0.2 = 0.30000000000000004`), which matters for money. Tax is worked out exactly for each
  band, added up, and rounded to the nearest cent **once**, at the end.
- **The breakdown table is part of the answer.** The brief says the current calculator is less
  accurate. A common mistake is applying one rate to the whole income. Showing each band makes
  the progressive calculation visible and gives support staff something to explain to a customer.
- **No JavaScript, no database.** The form sends the income in the web address (a GET request) and
  Ruby renders the result. This keeps the app simple and works in any browser. Each result also
  gets its own shareable link, and refreshing the page never asks to resubmit a form. Nothing is
  stored.
- **Forgiving input, plain-English errors.** People type money in different ways, so `$` and commas
  are accepted. Anything else gets a specific message explaining what to type.
- **Accessibility (aiming for WCAG 2.2 AA):**
  - A visible label and hint text, linked to the input.
  - Errors are linked to the input (`aria-describedby`, `aria-invalid`). The cursor returns to the
    input, so screen readers read the error out.
  - The browser tab title includes the answer or the error. Screen readers read the title when a
    page loads, which stands in for a JavaScript "live region".
  - After calculating, the page jumps straight to the results.
  - A real `<table>` with row and column headers, a summary list, and a clear focus ring for
    keyboard users.
  - Text colours meet AA contrast. The layout works on phones (checked down to 360px wide).
- **Income is kept out of the server logs.** An income is personal information, so `income` is
  added to Rails' filtered parameters. Logs show `income=[FILTERED]`.

## Assumptions

- The income is an **individual's yearly income before tax**, for a full tax year.
- The rates are the ones given in the brief (IRD rates for individuals).
- Bands are continuous. "$15,601 – $53,500" means anything **above** $15,600, so an income of
  $15,600.50 pays 17.5% on the last 50 cents.
- Incomes can include cents (up to 2 decimal places). Tax is rounded to the nearest cent, with
  half a cent rounding up.
- Only **income tax** is calculated. The ACC earners' levy, KiwiSaver, student loan repayments,
  tax credits and secondary tax codes are not included, and the page says so.
- Incomes above $1,000,000,000 are rejected as a likely typo.

## Possible next steps (not built, to keep the scope focused)

- Enter pay per week, fortnight or month as well as per year.
- Keep rates for past tax years, so older periods can be checked.
- Check the tax brackets when the app starts (ascending order, with the open-ended
  band last). Bands out of order would currently give the wrong tax with no error.
- Add the ACC earners' levy and student loan repayments for a full take-home estimate.
- Host it internally, so staff can use it from a link without installing Ruby.
