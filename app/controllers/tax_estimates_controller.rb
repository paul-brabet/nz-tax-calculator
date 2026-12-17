# Shows the calculator form and, when an income has been submitted, the result.
#
# The form uses GET, so the income appears in the web address (/?income=65000).
# That means any result can be bookmarked or pasted into a support ticket, and
# refreshing the page never asks "resubmit form?". Nothing is stored.
class TaxEstimatesController < ApplicationController
  def show
    @income_input = params[:income]
    return if @income_input.nil? # first visit: just show the empty form

    income, @error = TaxCalculator.parse_income(@income_input)

    if @error
      # 422 tells browsers and tests the input couldn't be used; the page still
      # renders normally with the error message.
      render :show, status: :unprocessable_content
    else
      @result = TaxCalculator.calculate(income)
    end
  end
end
