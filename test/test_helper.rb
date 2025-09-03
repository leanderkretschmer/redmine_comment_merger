# Test Helper für Redmine Comment Merger Plugin

# Redmine Test Helper laden
begin
  require File.expand_path(File.dirname(__FILE__) + '/../../../test/test_helper')
rescue LoadError
  # Fallback für verschiedene Redmine-Installationen
  require File.expand_path(File.dirname(__FILE__) + '/../../../../test/test_helper')
end

# Plugin-spezifische Test-Utilities
class ActiveSupport::TestCase
  # Helper-Methode um Berechtigungen zu einer Rolle hinzuzufügen
  def add_permission_to_role(role, permission)
    role.permissions = role.permissions + [permission]
    role.save!
  end
  
  # Helper-Methode um Berechtigungen von einer Rolle zu entfernen
  def remove_permission_from_role(role, permission)
    role.permissions = role.permissions - [permission]
    role.save!
  end
  
  # Helper-Methode um ein Journal mit Kommentar zu erstellen
  def create_journal_with_comment(issue, user, notes = 'Test comment')
    Journal.create!(
      journalized: issue,
      user: user,
      notes: notes,
      created_on: Time.current
    )
  end
  
  # Helper-Methode um zu prüfen ob ein Journal verschoben wurde
  def journal_moved?(journal)
    journal.reload
    journal.notes.include?('Kommentar verschoben zu Ticket') ||
    journal.notes.include?('Comment moved to issue')
  end
end

# Controller-Tests erweitern
class ActionController::TestCase
  # Helper-Methode für JSON-Responses
  def json_response
    JSON.parse(response.body)
  end
  
  # Helper-Methode um einen Benutzer anzumelden
  def login_as(user)
    @request.session[:user_id] = user.id
    User.current = user
  end
end