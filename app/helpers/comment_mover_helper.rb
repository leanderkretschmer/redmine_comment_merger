module CommentMoverHelper
  # Prüft ob der aktuelle Benutzer Kommentare verschieben darf
  def can_move_comments?(project = @project)
    User.current.allowed_to?(:move_journal_entries, project)
  end
  
  # Prüft ob ein spezifisches Journal verschoben werden darf
  def can_move_journal?(journal)
    return false unless journal.movable?
    return false unless can_move_comments?(journal.journalized.project)
    
    # Nur eigene Kommentare oder mit entsprechenden Rechten
    User.current == journal.user || 
    User.current.admin? || 
    User.current.allowed_to?(:manage_project, journal.journalized.project)
  end
  
  # Generiert den Link zum Verschieben eines Kommentars
  def move_comment_link(journal, options = {})
    return '' unless can_move_journal?(journal)
    
    link_to(
      l(:menu_move_comment),
      '#',
      :class => 'move-comment-link ' + (options[:class] || ''),
      :data => {
        :journal_id => journal.id,
        :issue_id => journal.journalized.id,
        :project_id => journal.journalized.project.id
      },
      :onclick => "showMoveCommentModal(#{journal.id}, #{journal.journalized.id}, '#{journal.journalized.project.identifier}'); return false;",
      :title => l(:label_move_comment)
    )
  end
  
  # Generiert das 3-Punkte-Menü für Kommentare
  def journal_context_menu(journal)
    return '' unless can_move_journal?(journal)
    
    content_tag :div, :class => 'journal-context-menu' do
      content_tag(:div, :class => 'context-menu-trigger', 
                  :onclick => "toggleJournalContextMenu(#{journal.id})") do
        content_tag(:span, '⋮', :class => 'context-menu-dots')
      end +
      content_tag(:div, :class => 'context-menu-dropdown', 
                  :id => "journal-context-menu-#{journal.id}", 
                  :style => 'display: none;') do
        content_tag(:ul, :class => 'context-menu-list') do
          content_tag(:li) do
            move_comment_link(journal, :class => 'context-menu-item')
          end
        end
      end
    end
  end
  
  # Formatiert die Verschiebungsnotiz
  def format_move_notice(text)
    # Erkennt Verschiebungsnotizen und formatiert sie speziell
    if text.include?('Kommentar verschoben zu Ticket') || text.include?('Comment moved to issue')
      content_tag(:div, :class => 'journal-move-notice') do
        content_tag(:i, :class => 'icon-move') + ' ' + simple_format(h(text))
      end
    else
      simple_format(h(text))
    end
  end
end