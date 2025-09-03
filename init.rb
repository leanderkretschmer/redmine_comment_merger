# Redmine Comment Merger Plugin
# Plugin zur Verschiebung von Kommentaren zwischen Tickets

Redmine::Plugin.register :redmine_comment_merger do
  name 'Redmine Comment Merger'
  author 'Plugin Author'
  description 'Ermöglicht das Verschieben von Kommentaren zwischen Redmine Tickets'
  version '1.0.0'
  url 'https://github.com/your-username/redmine_comment_merger'
  author_url 'https://github.com/your-username'

  requires_redmine :version_or_higher => '6.0.0'

  # Berechtigung für das Verschieben von Kommentaren
  permission :move_journal_entries, {
    :comment_mover => [:move, :show_move_form]
  }, :require => :member

  # Menü-Eintrag in der Projekt-Administration (optional)
  menu :project_menu, :comment_mover, { :controller => 'comment_mover', :action => 'index' }, 
       :caption => 'Comment Mover', :after => :issues, :param => :project_id
end

# Patches und Hooks laden
Rails.configuration.to_prepare do
  # Model Patches
  unless Journal.included_modules.include?(RedmineCommentMerger::Patches::JournalPatch)
    Journal.send(:include, RedmineCommentMerger::Patches::JournalPatch)
  end
  
  # Controller Patches
  unless IssuesController.included_modules.include?(RedmineCommentMerger::Patches::IssuesControllerPatch)
    IssuesController.send(:include, RedmineCommentMerger::Patches::IssuesControllerPatch)
  end
  
  # View Hooks registrieren
  require_dependency 'redmine_comment_merger/hooks/view_hooks'
end

# Zusätzliche Lokalisierungsdateien laden
require 'redmine_comment_merger/hooks/view_hooks'