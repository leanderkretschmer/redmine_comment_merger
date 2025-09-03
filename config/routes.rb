# Plugin routes
RedmineApp::Application.routes.draw do
  # Routes für Comment Mover
  resources :projects do
    resources :issues do
      resources :journals, :controller => 'comment_mover', :only => [] do
        member do
          get :show_move_form, :path => 'move_form'
          post :move, :path => 'move'
        end
      end
    end
  end
  
  # Alternative Route für direkten Zugriff
  match '/projects/:project_id/issues/:issue_id/journals/:journal_id/move_form' => 'comment_mover#show_move_form', 
        :via => :get, :as => 'move_comment_form'
  match '/projects/:project_id/issues/:issue_id/journals/:journal_id/move' => 'comment_mover#move', 
        :via => :post, :as => 'move_comment'
end