module RedmineCommentMerger
  module Validators
    class CommentMoveValidator
      attr_reader :journal, :target_issue, :user, :errors
      
      def initialize(journal, target_issue, user = User.current)
        @journal = journal
        @target_issue = target_issue
        @user = user
        @errors = []
      end
      
      # Hauptvalidierungsmethode
      def valid?
        @errors.clear
        
        validate_journal
        validate_target_issue
        validate_user_permissions
        validate_business_rules
        
        @errors.empty?
      end
      
      # Gibt alle Fehlermeldungen als String zurück
      def error_messages
        @errors.join(', ')
      end
      
      private
      
      def validate_journal
        if @journal.nil?
          @errors << I18n.t(:error_journal_not_found, :default => 'Kommentar nicht gefunden')
          return
        end
        
        unless @journal.notes.present?
          @errors << I18n.t(:error_only_comments_can_be_moved, :default => 'Nur Kommentare können verschoben werden')
        end
        
        # Prüfen ob Journal bereits verschoben wurde
        if journal_already_moved?
          @errors << I18n.t(:error_journal_already_moved, :default => 'Dieser Kommentar wurde bereits verschoben')
        end
      end
      
      def validate_target_issue
        if @target_issue.nil?
          @errors << I18n.t(:error_issue_not_found, :default => 'Ziel-Ticket nicht gefunden')
          return
        end
        
        # Prüfen ob Ziel-Issue sichtbar ist
        unless @target_issue.visible?(@user)
          @errors << I18n.t(:error_target_issue_not_visible, :default => 'Ziel-Ticket ist nicht sichtbar')
        end
        
        # Prüfen ob Ziel-Issue geschlossen ist
        if @target_issue.closed? && !allow_move_to_closed_issues?
          @errors << I18n.t(:error_cannot_move_to_closed_issue, :default => 'Kommentare können nicht zu geschlossenen Tickets verschoben werden')
        end
        
        # Prüfen ob es das gleiche Issue ist
        if @journal && @target_issue.id == @journal.journalized.id
          @errors << I18n.t(:error_cannot_move_to_same_issue, :default => 'Kommentar kann nicht zum gleichen Ticket verschoben werden')
        end
      end
      
      def validate_user_permissions
        if @user.nil? || @user.anonymous?
          @errors << I18n.t(:error_user_not_authenticated, :default => 'Benutzer nicht authentifiziert')
          return
        end
        
        # Grundberechtigung prüfen
        unless @user.allowed_to?(:move_journal_entries, @journal.journalized.project)
          @errors << I18n.t(:error_not_authorized_to_move_comments, :default => 'Keine Berechtigung zum Verschieben von Kommentaren')
        end
        
        # Berechtigung für Ziel-Projekt prüfen
        if @target_issue && !@user.allowed_to?(:add_issue_notes, @target_issue.project)
          @errors << I18n.t(:error_not_authorized_to_add_notes_to_target, :default => 'Keine Berechtigung zum Hinzufügen von Notizen im Ziel-Projekt')
        end
        
        # Prüfen ob Benutzer eigene Kommentare oder mit erweiterten Rechten verschieben darf
        unless can_move_journal?
          @errors << I18n.t(:error_not_authorized_to_move_this_comment, :default => 'Keine Berechtigung zum Verschieben dieses Kommentars')
        end
      end
      
      def validate_business_rules
        # Prüfen ob zu viele Kommentare in kurzer Zeit verschoben werden (Rate Limiting)
        if rate_limit_exceeded?
          @errors << I18n.t(:error_rate_limit_exceeded, :default => 'Zu viele Verschiebungen in kurzer Zeit. Bitte warten Sie.')
        end
        
        # Prüfen ob Kommentar zu alt ist (optional)
        if comment_too_old?
          @errors << I18n.t(:error_comment_too_old, :default => 'Kommentar ist zu alt zum Verschieben')
        end
      end
      
      def journal_already_moved?
        return false unless @journal
        
        @journal.notes.include?('Kommentar verschoben zu Ticket') ||
        @journal.notes.include?('Comment moved to issue')
      end
      
      def can_move_journal?
        return false unless @journal && @user
        
        # Admin kann alles
        return true if @user.admin?
        
        # Projektmanager können alle Kommentare verschieben
        return true if @user.allowed_to?(:manage_project, @journal.journalized.project)
        
        # Benutzer können nur eigene Kommentare verschieben
        @user == @journal.user
      end
      
      def allow_move_to_closed_issues?
        # Konfigurierbar: Standardmäßig nicht erlaubt
        Setting.plugin_redmine_comment_merger.try(:[], 'allow_move_to_closed_issues') == '1'
      end
      
      def rate_limit_exceeded?
        return false unless @user
        
        # Prüfen ob Benutzer in den letzten 5 Minuten mehr als 10 Kommentare verschoben hat
        recent_moves = Journal.joins(:journalized)
                             .where(user: @user)
                             .where('journals.updated_on > ?', 5.minutes.ago)
                             .where('journals.notes LIKE ?', '%Kommentar verschoben zu Ticket%')
                             .count
        
        recent_moves >= 10
      end
      
      def comment_too_old?
        return false unless @journal
        
        # Konfigurierbar: Standardmäßig 30 Tage
        max_age_days = Setting.plugin_redmine_comment_merger.try(:[], 'max_comment_age_days').to_i
        max_age_days = 30 if max_age_days <= 0
        
        @journal.created_on < max_age_days.days.ago
      end
    end
  end
end