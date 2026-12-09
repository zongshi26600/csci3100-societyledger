Rails.application.routes.draw do
  root "claims#index"
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  patch "workspace", to: "sessions#switch"
  resources :claims, only: %i[index show new create edit update] do
    member do
      post :approve
      post :reject
      post :resubmit
      get :receipt
    end
  end
  get "up", to: "rails/health#show"
end
