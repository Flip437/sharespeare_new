Rails.application.routes.draw do
  resource :session
  resource :registration, only: %i[new create]
  resources :passwords, param: :token

  # Catalogue des livres des autres lecteurs, et demande d'emprunt depuis la fiche
  resources :books, only: %i[index show] do
    resources :borrows, only: :create
  end

  # Gestion de ma bibliothèque
  namespace :my do
    resources :book_copies, path: "books", except: :show do
      get :lookup, on: :collection
    end
  end

  # Mes demandes d'emprunt (envoyées et reçues)
  resources :borrows, only: :index do
    member do
      patch :accept
      patch :decline
      patch :cancel
      patch :finish
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "books#index"

  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
end
