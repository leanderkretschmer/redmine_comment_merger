module RedmineCommentMerger
  module Hooks
    class ViewHooks < Redmine::Hook::ViewListener
      # Hook für das Issue-Detail-View um JavaScript und CSS einzubinden
      def view_issues_show_description_bottom(context = {})
        return '' unless context[:issue]
        
        issue = context[:issue]
        project = issue.project
        
        # Prüfen ob Benutzer Berechtigung hat
        return '' unless User.current.allowed_to?(:move_journal_entries, project)
        
        # JavaScript und CSS einbinden
        javascript_include_tag('comment_mover', :plugin => 'redmine_comment_merger') +
        stylesheet_link_tag('comment_mover', :plugin => 'redmine_comment_merger') +
        render_move_comment_modal(issue, project)
      end
      
      # Hook für Journal-Einträge um das Kontext-Menü hinzuzufügen
      def view_issues_history_journal_bottom(context = {})
        return '' unless context[:journal]
        
        journal = context[:journal]
        
        # Nur für Kommentare (nicht für Änderungshistorie)
        return '' unless journal.notes.present?
        
        # Berechtigung prüfen
        return '' unless User.current.allowed_to?(:move_journal_entries, journal.journalized.project)
        
        # Kontext-Menü rendern
        render_journal_context_menu(journal)
      end
      
      private
      
      def render_move_comment_modal(issue, project)
        <<-HTML.html_safe
        <!-- Move Comment Modal -->
        <div id="move-comment-modal" class="modal" style="display: none;">
          <div class="modal-content">
            <div class="modal-header">
              <h3>#{l(:label_move_comment)}</h3>
              <span class="close" onclick="closeMoveCommentModal()">&times;</span>
            </div>
            
            <div class="modal-body">
              <form id="move-comment-form" class="move-comment-form">
                <input type="hidden" id="current-journal-id" name="journal_id" value="">
                <input type="hidden" id="current-issue-id" name="issue_id" value="#{issue.id}">
                <input type="hidden" id="current-project-id" name="project_id" value="#{project.id}">
                
                <div class="form-group">
                  <label for="target_issue_id">#{l(:label_target_issue_id)}:</label>
                  <input type="number" id="target_issue_id" name="target_issue_id" 
                         class="form-control" placeholder="#{l(:placeholder_enter_issue_id)}" 
                         required min="1">
                  <small class="help-text">#{l(:help_text_target_issue)}</small>
                </div>
                
                <div class="form-group">
                  <div class="comment-preview">
                    <strong>#{l(:label_comment_to_move)}:</strong>
                    <div id="comment-content" class="comment-content"></div>
                    <div id="comment-meta" class="comment-meta"></div>
                  </div>
                </div>
                
                <div class="form-group warning-box">
                  <div class="warning-icon">⚠️</div>
                  <div class="warning-text">
                    <strong>#{l(:warning_move_comment)}</strong><br>
                    #{l(:warning_move_comment_description)}
                  </div>
                </div>
                
                <div class="form-actions">
                  <button type="submit" class="btn btn-primary" id="move-comment-submit">
                    #{l(:button_move_comment)}
                  </button>
                  <button type="button" class="btn btn-secondary" onclick="closeMoveCommentModal()">
                    #{l(:button_cancel)}
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>
        
        <div id="move-comment-overlay" class="modal-overlay" style="display: none;" onclick="closeMoveCommentModal()"></div>
        HTML
      end
      
      def render_journal_context_menu(journal)
        return '' unless can_move_journal?(journal)
        
        <<-HTML.html_safe
        <div class="journal-context-menu" style="float: right; margin-top: -20px;">
          <div class="context-menu-trigger" onclick="toggleJournalContextMenu(#{journal.id})" title="#{l(:label_actions)}">
            <span class="context-menu-dots">⋮</span>
          </div>
          <div class="context-menu-dropdown" id="journal-context-menu-#{journal.id}" style="display: none;">
            <ul class="context-menu-list">
              <li>
                <a href="#" class="context-menu-item move-comment-link" 
                   onclick="showMoveCommentModal(#{journal.id}, #{journal.journalized.id}, '#{journal.journalized.project.identifier}', '#{escape_javascript(journal.notes)}', '#{journal.user.name}', '#{format_time(journal.created_on)}'); return false;">
                  #{l(:menu_move_comment)}
                </a>
              </li>
            </ul>
          </div>
        </div>
        HTML
      end
      
      def can_move_journal?(journal)
        return false unless journal.notes.present?
        return false unless User.current.allowed_to?(:move_journal_entries, journal.journalized.project)
        
        # Nur eigene Kommentare oder mit entsprechenden Rechten
        User.current == journal.user || 
        User.current.admin? || 
        User.current.allowed_to?(:manage_project, journal.journalized.project)
      end
    end
  end
end