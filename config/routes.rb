# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :users
  resources :users, only: [:show]
  resource :api_doc, only: [:show]

  resources :analyses, shallow: true, as: :mdas do
    resources :operations, only: [:index, :show, :destroy] do
      get "exports/new", to: "operation_exports#new"
    end
    get "exports/new", to: "analysis_exports#new"
  end

  resources :design_projects

  namespace :api do
    namespace :v1, defaults: { format: :json } do
      resources :analyses, shallow: true, as: :mdas, only: [:index, :show, :create, :update] do
        resources :disciplines, only: [:index, :create, :update, :destroy], shallow: false
        resources :connections, only: [:create, :update, :destroy], shallow: false
        resources :variables, only: [:index, :show], shallow: false
        resources :operations, only: [:show, :create, :update, :destroy] do
          resource :sensitivity_analysis, only: [:show]
        end
        resource :openmdao_impl, only: [:show, :update]
        resource :parameterization, only: [:update]
        resource :journal, only: [:show]
        get "exports/new"
        get "comparisons/new"
      end
      resources :operations, only: [:create]
      resources :users, only: [:update] do
        resource :api_key
      end
      resources :user_roles, only: [:index, :update, :destroy]
      resource :versioning, only: [:show]
      resources :design_projects, only: [:index, :show, :create]
    end
  end

  get "/changelog" => "infos#changelog"

  authenticated :user do
    root to: "analyses#index", as: :authenticated_root
  end
  root to: redirect("users/sign_in")

  # swagger files used by the API doc page: signed in users only
  authenticate :user do
    mount Rswag::Api::Engine => "/api_doc"
  end
end
