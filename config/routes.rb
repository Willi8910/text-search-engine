Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  resources :documents, only: [:index, :create, :destroy]
  resources :searches, only: [:new, :create]

  root "documents#index"
end
