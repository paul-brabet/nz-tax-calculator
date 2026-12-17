require "rails_helper"

# Specs for the calculator page the way a person uses it: load it, enter an
# income, and check what's shown.
RSpec.describe "Tax estimate page", type: :request do
  # The rendered page, parsed so we can look things up with CSS selectors.
  def page = Nokogiri::HTML5(response.body)
  def text_at(selector) = page.at_css(selector)&.text&.strip

  it "shows an empty form and no results on first visit" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(text_at("title")).to eq("NZ Income Tax Calculator")
    expect(text_at("label[for=income]")).to eq("Annual income before tax")
    expect(page.at_css("input#income[aria-describedby=income-hint]")).to be_present
    expect(page.at_css("#results")).to be_nil
  end

  it "shows the tax for each test case in the brief" do
    {
      "10000"  => "$1,050.00",
      "35000"  => "$5,033.00",
      "100000" => "$22,877.50",
      "220000" => "$64,877.50"
    }.each do |income, expected_tax|
      get root_path(income: income)

      expect(response).to have_http_status(:ok)
      expect(text_at(".headline__amount")).to eq(expected_tax), "income #{income}"
    end
  end

  it "shows take-home pay, rates and a band-by-band breakdown" do
    get root_path(income: "100000")

    summary = page.css(".summary dd").map(&:text).join(" ")
    expect(text_at("h2#results-heading")).to eq("Tax on $100,000.00 a year")
    expect(summary).to include("$77,122.50", "22.88%", "33%")
    expect(page.css("tbody tr").size).to eq(5)
    expect(page.css("tbody th").map(&:text)).to include("$15,601 – $53,500")
    expect(page.css("tfoot td").map(&:text)).to include("$22,877.50")
  end

  it "puts the answer in the page title, for screen readers and browser tabs" do
    get root_path(income: "35000")

    expect(text_at("title")).to eq("Tax on $35,000.00: $5,033.00 – NZ Income Tax Calculator")
  end

  it "accepts dollar signs and commas" do
    get root_path(income: "$35,000")

    expect(text_at(".headline__amount")).to eq("$5,033.00")
    expect(page.at_css("input#income")["value"]).to eq("$35,000") # keeps what the person typed
  end

  it "shows a clear, accessible error and no result for invalid input" do
    get root_path(income: "35k")

    expect(response).to have_http_status(:unprocessable_content)
    expect(text_at("title")).to start_with("Error: ")
    expect(text_at("#income-error")).to include("Use numbers only")
    expect(page.at_css("input#income[aria-invalid=true][aria-describedby='income-hint income-error'][autofocus]"))
      .to be_present
    expect(page.at_css("#results")).to be_nil
  end

  it "asks for an income when the form is submitted empty" do
    get root_path(income: "")

    expect(response).to have_http_status(:unprocessable_content)
    expect(text_at("#income-error")).to include("Enter an annual income")
  end
end
