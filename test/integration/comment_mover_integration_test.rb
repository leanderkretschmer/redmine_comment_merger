require File.expand_path('../../test_helper', __FILE__)

class CommentMoverIntegrationTest < Redmine::IntegrationTest
  fixtures :projects, :users, :roles, :members, :member_roles,
           :issues, :issue_statuses, :versions,
           :trackers, :projects_trackers,
           :issue_categories, :enabled_modules,
           :enumerations, :attachments, :workflows,
           :custom_fields, :custom_values, :custom_fields_projects,
           :custom_fields_trackers, :time_entries, :journals, :journal_details

  def setup
    @project = Project.find(1)
    @user = User.find(2)
    @manager_role = Role.find(1)
    @developer_role = Role.find(2)
    
    # Plugin aktivieren
    @project.enabled_modules << EnabledModule.new(name: 'comment_mover')
    
    # Berechtigung hinzufügen
    add_permission_to_role(@manager_role, :move_comments)
    add_permission_to_role(@developer_role, :move_comments)
    
    # Issues erstellen
    @source_issue = Issue.create!(
      project: @project,
      tracker: @project.trackers.first,
      author: @user,
      subject: 'Source Issue',
      description: 'Source issue description'
    )
    
    @target_issue = Issue.create!(
      project: @project,
      tracker: @project.trackers.first,
      author: @user,
      subject: 'Target Issue',
      description: 'Target issue description'
    )
    
    # Journal mit Kommentar erstellen
    @journal = create_journal_with_comment(@source_issue, @user, 'Test comment to move')
  end
  
  def test_complete_comment_move_workflow
    log_user('jsmith', 'jsmith')
    
    # 1. Issue-Seite aufrufen
    get "/issues/#{@source_issue.id}"
    assert_response :success
    assert_select 'div.journal', count: 1
    
    # 2. Move-Form anzeigen
    get "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/show_move_form"
    assert_response :success
    assert_select 'form#comment-move-form'
    assert_select 'input#target_issue_id'
    assert_select 'div.comment-preview'
    
    # 3. Kommentar verschieben
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: @target_issue.id },
         xhr: true
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert json_response['success']
    assert_match(/erfolgreich verschoben/, json_response['message'])
    
    # 4. Prüfen ob Kommentar verschoben wurde
    @journal.reload
    assert journal_moved?(@journal)
    
    # 5. Prüfen ob neues Journal im Ziel-Issue erstellt wurde
    target_journals = @target_issue.journals.where('notes LIKE ?', '%Test comment to move%')
    assert_equal 1, target_journals.count
    
    # 6. Ziel-Issue aufrufen und neuen Kommentar prüfen
    get "/issues/#{@target_issue.id}"
    assert_response :success
    assert_select 'div.journal' do
      assert_select 'div.wiki', text: /Test comment to move/
      assert_select 'div.wiki', text: /Verschoben von Ticket/
    end
  end
  
  def test_move_without_permission
    # Berechtigung entfernen
    remove_permission_from_role(@developer_role, :move_comments)
    
    log_user('jsmith', 'jsmith')
    
    # Move-Form sollte nicht verfügbar sein
    get "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/show_move_form"
    assert_response :forbidden
    
    # Move-Aktion sollte fehlschlagen
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: @target_issue.id },
         xhr: true
    
    assert_response :forbidden
  end
  
  def test_move_to_invisible_issue
    # Privates Projekt erstellen
    private_project = Project.create!(
      name: 'Private Project',
      identifier: 'private-project',
      is_public: false
    )
    
    private_issue = Issue.create!(
      project: private_project,
      tracker: private_project.trackers.first || Tracker.first,
      author: User.find(1), # Admin
      subject: 'Private Issue',
      description: 'Private issue description'
    )
    
    log_user('jsmith', 'jsmith')
    
    # Move zu unsichtbarem Issue sollte fehlschlagen
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: private_issue.id },
         xhr: true
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response['success']
    assert_match(/nicht sichtbar/, json_response['message'])
  end
  
  def test_move_to_same_issue
    log_user('jsmith', 'jsmith')
    
    # Move zum gleichen Issue sollte fehlschlagen
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: @source_issue.id },
         xhr: true
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response['success']
    assert_match(/gleichen Ticket/, json_response['message'])
  end
  
  def test_move_already_moved_comment
    log_user('jsmith', 'jsmith')
    
    # Ersten Move durchführen
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: @target_issue.id },
         xhr: true
    
    assert_response :success
    
    # Zweiten Move versuchen (sollte fehlschlagen)
    another_issue = Issue.create!(
      project: @project,
      tracker: @project.trackers.first,
      author: @user,
      subject: 'Another Issue',
      description: 'Another issue description'
    )
    
    post "/projects/#{@project.id}/issues/#{@source_issue.id}/journals/#{@journal.id}/move",
         params: { target_issue_id: another_issue.id },
         xhr: true
    
    assert_response :success
    json_response = JSON.parse(response.body)
    assert_not json_response['success']
    assert_match(/bereits verschoben/, json_response['message'])
  end
  
  def test_javascript_and_css_inclusion
    log_user('jsmith', 'jsmith')
    
    get "/issues/#{@source_issue.id}"
    assert_response :success
    
    # Prüfen ob JavaScript und CSS eingebunden sind
    assert_select 'script[src*="comment_mover.js"]'
    assert_select 'link[href*="comment_mover.css"]'
  end
  
  private
  
  def log_user(login, password)
    User.current = nil
    post '/login', params: {
      username: login,
      password: password
    }
    assert_redirected_to '/my/page'
    User.current = User.find_by_login(login)
  end
end