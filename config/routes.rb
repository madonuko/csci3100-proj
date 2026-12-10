Rails.application.routes.draw do
  root "societies#index"
  resource :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]
  resource :registration, only: %i[new create]
  resource :account, only: %i[edit update]
  resources :societies, only: %i[index show new create edit update] do
    resources :memberships, only: %i[create update destroy]
    resource :budget_adjustment, only: :create, module: :societies
    resources :expense_claims, only: %i[index show new create edit update] do
      scope module: :expense_claims do
        resource :approval, only: :create
        resource :rejection, only: :create
        resource :revision_request, only: :create
        resource :resubmission, only: :create
        resources :receipts, only: :show
      end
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
