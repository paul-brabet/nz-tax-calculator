Rails.application.routes.draw do
  # The calculator is the whole app, so it lives on the home page.
  # Results are shareable links, e.g. /?income=65000
  root "tax_estimates#show"

  # Health check for hosting platforms: returns 200 if the app boots.
  get "up" => "rails/health#show", as: :rails_health_check
end
