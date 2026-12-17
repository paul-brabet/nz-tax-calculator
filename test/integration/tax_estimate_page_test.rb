require "test_helper"

# Tests the calculator page the way a person uses it: load it, enter an
# income, and check what's shown.
class TaxEstimatePageTest < ActionDispatch::IntegrationTest
  test "first visit shows an empty form and no results" do
    get root_path

    assert_response :success
    assert_select "title", "NZ Income Tax Calculator"
    assert_select "label[for=income]", "Annual income before tax"
    assert_select "input#income[aria-describedby=income-hint]"
    assert_select "#results", count: 0
  end

  test "shows the tax for each test case in the brief" do
    {
      "10000"  => "$1,050.00",
      "35000"  => "$5,033.00",
      "100000" => "$22,877.50",
      "220000" => "$64,877.50"
    }.each do |income, expected_tax|
      get root_path(income: income)

      assert_response :success
      assert_select ".headline__amount", expected_tax
    end
  end

  test "result shows take-home pay, rates and a band-by-band breakdown" do
    get root_path(income: "100000")

    assert_select "h2#results-heading", "Tax on $100,000.00 a year"
    assert_select ".summary dd", /\$77,122.50/
    assert_select ".summary dd", /22.88%/
    assert_select ".summary dd", /33%/
    assert_select "tbody tr", 5
    assert_select "tbody th", "$15,601 – $53,500"
    assert_select "tfoot td", "$22,877.50"
  end

  test "page title carries the answer, for screen readers and browser tabs" do
    get root_path(income: "35000")

    assert_select "title", "Tax on $35,000.00: $5,033.00 – NZ Income Tax Calculator"
  end

  test "accepts dollar signs and commas" do
    get root_path(income: "$35,000")

    assert_select ".headline__amount", "$5,033.00"
    assert_select "input#income[value=?]", "$35,000" # keeps what the person typed
  end

  test "invalid input shows a clear, accessible error and no result" do
    get root_path(income: "35k")

    assert_response :unprocessable_content
    assert_select "title", /\AError: /
    assert_select "#income-error", /Use numbers only/
    assert_select "input#income[aria-invalid=true][aria-describedby='income-hint income-error'][autofocus]"
    assert_select "#results", count: 0
  end

  test "an empty submission asks for an income" do
    get root_path(income: "")

    assert_response :unprocessable_content
    assert_select "#income-error", /Enter an annual income/
  end
end
