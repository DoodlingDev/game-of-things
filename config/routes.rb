Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"

  get "join", to: "games#join_by_code", as: :join

  resources :games, only: [:create, :show], param: :code do
    member do
      post :join
      post :start
      post :answer
      post :skip
      post :guess
      post :tentative_guess
      post :end_game
    end
  end
end
