Rails.application.routes.draw do
  # API v1
  namespace :api do
    namespace :v1 do
      resources :agencies, only: [:index, :show] do
        member do
          get :stats
        end
      end

      resources :topics, only: [:index, :show] do
        member do
          get :stats
        end
      end
    end
  end

  # Pages
  get "developers", to: "pages#developers"

  # Agencies
  resources :agencies, only: [:index, :show]

  # Topics
  resources :topics, only: [:index, :show]

  # CFR browsing
  resources :cfr_titles, only: [:index, :show], path: "cfr" do
    member do
      get :show_with_text
    end
  end
  root "agencies#index"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", :as => :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
