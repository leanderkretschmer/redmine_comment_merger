module RedmineCommentMerger
  module Patches
    module JournalPatch
      def self.included(base)
        base.extend(ClassMethods)
        base.send(:include, InstanceMethods)
        
        base.class_eval do
          # Validierung für Kommentar-Verschiebung
          validate :validate_move_permissions, :if => :being_moved?
          
          # Callback für Verschiebungsprotokollierung
          after_update :log_journal_move, :if => :move_logged?
          
          attr_accessor :being_moved, :move_target_issue, :move_logged
        end
      end
      
      module ClassMethods
        # Finde verschiebbare Journals (nur Kommentare)
        def movable
          where.not(notes: [nil, ''])
        end
        
        # Finde Journals die verschoben wurden
        def moved
          where("notes LIKE ?", "%Kommentar verschoben zu Ticket%")
        end
      end
      
      module InstanceMethods
        # Prüft ob das Journal ein Kommentar ist (verschiebbar)
        def movable?
          notes.present? && !notes.strip.empty?
        end
        
        # Prüft ob das Journal gerade verschoben wird
        def being_moved?
          @being_moved == true
        end
        
        # Prüft ob die Verschiebung protokolliert werden soll
        def move_logged?
          @move_logged == true
        end
        
        # Markiert Journal als verschoben
        def mark_as_moved_to(target_issue)
          @being_moved = true
          @move_target_issue = target_issue
        end
        
        # Erstellt eine Kopie des Journals für ein anderes Issue
        def create_copy_for_issue(target_issue, moving_user = User.current)
          return nil unless movable?
          
          new_journal = Journal.new(
            journalized: target_issue,
            user: self.user,
            notes: self.notes,
            created_on: self.created_on,
            private_notes: self.private_notes
          )
          
          # Verschiebungshinweis hinzufügen
          move_info = "\n\n---\n*#{I18n.t(:text_moved_from_issue, :issue_id => self.journalized.id)} #{I18n.t(:text_by_user, :user => moving_user.name)} #{I18n.t(:text_on_date, :date => Time.current.strftime('%d.%m.%Y %H:%M'))}*"
          new_journal.notes += move_info
          
          new_journal
        end
        
        # Aktualisiert das ursprüngliche Journal mit Verschiebungshinweis
        def update_with_move_notice(target_issue, moving_user = User.current)
          move_notice = "*#{I18n.t(:text_comment_moved_to_issue, :issue_id => target_issue.id)} #{I18n.t(:text_by_user, :user => moving_user.name)} #{I18n.t(:text_on_date, :date => Time.current.strftime('%d.%m.%Y %H:%M'))}*"
          
          @move_logged = true
          update!(
            notes: move_notice,
            private_notes: false
          )
        end
        
        # Prüft ob der Benutzer das Journal verschieben darf
        def movable_by?(user = User.current)
          return false unless movable?
          
          # Berechtigung prüfen
          return false unless user.allowed_to?(:move_journal_entries, journalized.project)
          
          # Nur eigene Kommentare oder Admin/Manager können verschieben
          user == self.user || user.admin? || user.allowed_to?(:manage_project, journalized.project)
        end
        
        private
        
        def validate_move_permissions
          unless movable_by?(User.current)
            errors.add(:base, I18n.t(:error_not_authorized_to_move_comment))
          end
          
          if @move_target_issue && !@move_target_issue.visible?(User.current)
            errors.add(:base, I18n.t(:error_target_issue_not_visible))
          end
        end
        
        def log_journal_move
          Rails.logger.info "Journal #{id} moved from issue #{journalized.id} to issue #{@move_target_issue&.id} by user #{User.current.login}"
        end
      end
    end
  end
end