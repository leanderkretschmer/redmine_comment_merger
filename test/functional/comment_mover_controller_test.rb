require File.expand_path('../../test_helper', __FILE__)

class CommentMoverControllerTest < ActionController::TestCase
  fixtures :projects, :users, :issues, :journals, :journal_details, :roles, :members, :member_roles
  
  def setup
    @project = Project.find(1)
    @user = User.find(2)
    @issue = Issue.find(1)
    @target_issue = Issue.find(2)
    
    # Journal mit Kommentar erstellen
    @journal = Journal.create!(
      journalized: @issue,
      user: @user,
      notes: 'Test Kommentar zum Verschieben'
    )
    
    # Berechtigung hinzufügen
    role = Role.find(1)
    role.add_permission!(:move_journal_entries)
    
    @request.session[:user_id] = @user.id
  end
  
  def test_move_comment_success
    post :move, :params => {
      :project_id => @project.identifier,
      :issue_id => @issue.id,
      :journal_id => @journal.id,
      :target_issue_id => @target_issue.id
    }, :xhr => true
    
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert json_response['success']
    assert_includes json_response['message'], @target_issue.id.to_s
  end
  
  def test_move_comment_invalid_target
    post :move, :params => {
      :project_id => @project.identifier,
      :issue_id => @issue.id,
      :journal_id => @journal.id,
      :target_issue_id => 99999
    }, :xhr => true
    
    assert_response :unprocessable_entity
    
    json_response = JSON.parse(response.body)
    assert json_response['error']
    assert_includes json_response['error'], 'nicht gefunden'
  end
  
  def test_move_comment_without_permission
    # Berechtigung entfernen
    role = Role.find(1)
    role.remove_permission!(:move_journal_entries)
    
    post :move, :params => {
      :project_id => @project.identifier,
      :issue_id => @issue.id,
      :journal_id => @journal.id,
      :target_issue_id => @target_issue.id
    }, :xhr => true
    
    assert_response :forbidden
  end
  
  def test_move_comment_same_issue
    post :move, :params => {
      :project_id => @project.identifier,
      :issue_id => @issue.id,
      :journal_id => @journal.id,
      :target_issue_id => @issue.id
    }, :xhr => true
    
    assert_response :unprocessable_entity
    
    json_response = JSON.parse(response.body)
    assert json_response['error']
    assert_includes json_response['error'], 'gleichen Ticket'
  end
  
  def test_show_move_form
    get :show_move_form, :params => {
      :project_id => @project.identifier,
      :issue_id => @issue.id,
      :journal_id => @journal.id
    }, :xhr => true
    
    assert_response :success
    assert_template :partial => '_move_form'
  end
end