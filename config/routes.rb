Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  resources :documents, only: [ :index, :show, :create, :destroy ]
  resources :searches, only: [ :index, :new, :create, :show ]

  root "documents#index"
end
