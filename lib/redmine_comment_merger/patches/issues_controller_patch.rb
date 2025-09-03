module RedmineCommentMerger
  module Patches
    module IssuesControllerPatch
      def self.included(base)
        base.send(:include, InstanceMethods)
        base.class_eval do
          # Helper für Views verfügbar machen
          helper :comment_mover
          
          # Berechtigung für Kommentar-Verschiebung prüfen
          before_action :check_move_comment_permission, :only => [:show]
        end
      end
      
      module InstanceMethods
        private
        
        def check_move_comment_permission
          @can_move_comments = User.current.allowed_to?(:move_journal_entries, @project)
        end
      end
    end
  end
end