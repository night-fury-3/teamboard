Rails.application.routes.draw do
  root "dashboard#index"
  get "dashboard/index"
  devise_for :users

  authenticate :user, ->(user) { user.admin? } do
    require "sidekiq/web"
    mount Sidekiq::Web => "/sidekiq"
  end

  resources :projects do
    resources :tasks, shallow: true do
      member do
        patch :close
      end
      resources :comments, shallow: true, only: %i[new create edit update destroy]
    end
  end

  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resources :projects do
        resources :tasks, only: %i[index create]
      end
      resources :tasks, only: %i[show update destroy]
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
