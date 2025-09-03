require File.expand_path('../../test_helper', __FILE__)

class CommentMoveValidatorTest < ActiveSupport::TestCase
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
    
    User.current = @user
  end
  
  def test_valid_move
    # Berechtigung hinzufügen
    role = Role.find(1)
    role.add_permission!(:move_journal_entries)
    
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, @target_issue, @user
    )
    
    assert validator.valid?, "Validator sollte gültig sein: #{validator.error_messages}"
  end
  
  def test_invalid_without_permission
    # Berechtigung entfernen
    role = Role.find(1)
    role.remove_permission!(:move_journal_entries)
    
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, @target_issue, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'Keine Berechtigung'
  end
  
  def test_invalid_nil_journal
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      nil, @target_issue, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'nicht gefunden'
  end
  
  def test_invalid_nil_target_issue
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, nil, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'nicht gefunden'
  end
  
  def test_invalid_same_issue
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, @issue, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'gleichen Ticket'
  end
  
  def test_invalid_empty_notes
    @journal.update!(notes: '')
    
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, @target_issue, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'Nur Kommentare'
  end
  
  def test_invalid_already_moved
    @journal.update!(notes: 'Kommentar verschoben zu Ticket #123')
    
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(
      @journal, @target_issue, @user
    )
    
    assert_not validator.valid?
    assert_includes validator.error_messages, 'bereits verschoben'
  end
end