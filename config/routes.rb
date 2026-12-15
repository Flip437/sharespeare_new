Rails.application.routes.draw do
  resource :session
  resource :registration, only: %i[new create]
  resources :passwords, param: :token

  # Catalogue des livres des autres lecteurs, et demande d'emprunt depuis la fiche
  resources :books, only: %i[index show] do
    resources :borrows, only: :create
    resource :bookmark, only: %i[create destroy]
    resource :rating, only: %i[create destroy]
  end

  # Livres mis de côté
  resources :bookmarks, only: :index

  # Mon profil : informations publiques, puis e-mail et mot de passe
  resource :profile, only: %i[edit update destroy] do
    patch :credentials
  end

  # Page publique d'un lecteur et de ses livres
  resources :readers, only: :show do
    resource :follow, only: %i[create destroy]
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

  # Back-office (comptes admin uniquement)
  namespace :admin do
    root "dashboard#show"
    resources :users, only: %i[index show] do
      patch :toggle_admin, on: :member
    end
    resources :book_copies, path: "books", only: %i[index destroy]
    resources :borrows, only: :index
  end

  get "up" => "rails/health#show", as: :rails_health_check

  # Page d'accueil publique ; les lecteurs connectés vont au catalogue.
  resource :cookie_consent, only: %i[show update], path: "cookies"
  get "mentions-legales", to: "legal#notice", as: :legal_notice
  get "confidentialite", to: "legal#privacy", as: :privacy

  root "home#show"

  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
end
