Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      get "health", to: ->(_) { [200, { "Content-Type" => "application/json" }, [{ status: "ok" }.to_json]] }

      resources :consents, only: [:index, :create] do
        collection { delete :destroy }
      end

      resources :reports, only: [:index, :show] do
        member do
          post :analyze
          post :chat
          post   "chat/stream",  to: "reports#chat_stream"
          post   "chat/image",   to: "reports#chat_image"
          get    :chat,          to: "reports#chat_history"
        end
      end

      resources :jobs, only: [:show], controller: "analysis_jobs"

      get "markers/:marker", to: "markers#show", as: :marker
    end
  end
end
