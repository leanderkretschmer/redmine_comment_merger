module RedmineCommentMerger
  module Hooks
    class ViewHooks < Redmine::Hook::ViewListener
      # Hook für das Issue-Detail-View um JavaScript und CSS einzubinden
      def view_layouts_base_html_head(context = {})
        # Nur auf Issue-Seiten laden
        return '' unless context[:controller] && context[:controller].controller_name == 'issues'
        
        # JavaScript und CSS einbinden
        javascript_include_tag('comment_mover', :plugin => 'redmine_comment_merger') +
        stylesheet_link_tag('comment_mover', :plugin => 'redmine_comment_merger')
      end
      
      # Hook für das Modal und JavaScript am Ende der Seite
      def view_issues_show_details_bottom(context = {})
        return '' unless context[:issue]
        
        issue = context[:issue]
        project = issue.project
        
        # Prüfen ob Benutzer Berechtigung hat
        return '' unless User.current.allowed_to?(:move_journal_entries, project)
        
        # Modal und JavaScript für alle Journals hinzufügen
        render_move_comment_modal(issue, project) + render_journal_buttons_script(issue)
      end
      
      # Alternative: Hook für einzelne Journal-Einträge
      def view_issues_history_journal_bottom(context = {})
        return '' unless context[:journal]
        
        journal = context[:journal]
        
        # Nur für Kommentare (nicht für Änderungshistorie)
        return '' unless journal.notes.present?
        
        # Berechtigung prüfen
        return '' unless User.current.allowed_to?(:move_journal_entries, journal.journalized.project)
        
        # Move-Button rendern
        render_journal_move_button(journal)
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
      
      def render_journal_move_button(journal)
        return '' unless can_move_journal?(journal)
        
        <<-HTML.html_safe
        <div class="journal-move-button">
          <button type="button" class="move-comment-btn" 
                  onclick="showMoveCommentModal(#{journal.id}, #{journal.journalized.id}, '#{journal.journalized.project.identifier}', '#{escape_javascript(journal.notes)}', '#{journal.user.name}', '#{format_time(journal.created_on)}'); return false;"
                  title="#{l(:menu_move_comment)}">
            <i class="icon icon-move"></i>
          </button>
        </div>
        HTML
      end
      
      def render_journal_buttons_script(issue)
        <<-HTML.html_safe
        <script type="text/javascript">
          $(document).ready(function() {
            // Buttons zu allen Journal-Einträgen hinzufügen
            $('.journal').each(function() {
              var journalElement = $(this);
              var journalId = journalElement.attr('id');
              
              if (journalId && journalId.match(/change-\d+/)) {
                var id = journalId.replace('change-', '');
                var notesElement = journalElement.find('.wiki');
                
                if (notesElement.length > 0 && notesElement.text().trim() !== '') {
                  var buttonHtml = '<div class="journal-move-button">' +
                    '<button type="button" class="move-comment-btn" ' +
                    'onclick="showMoveCommentModal(' + id + ', #{issue.id}, \'#{issue.project.identifier}\', \'\', \'\', \'\'); return false;" ' +
                    'title="#{l(:menu_move_comment)}">' +
                    '<i class="icon icon-move"></i>' +
                    '</button>' +
                    '</div>';
                  
                  journalElement.css('position', 'relative');
                  journalElement.append(buttonHtml);
                }
              }
            });
          });
        </script>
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