module RedmineCommentMerger
  class Configuration
    # Standard-Konfigurationswerte
    DEFAULT_SETTINGS = {
      'allow_move_to_closed_issues' => '0',
      'max_comment_age_days' => '30',
      'rate_limit_moves_per_hour' => '10',
      'require_move_reason' => '0',
      'notify_users_on_move' => '1',
      'log_moves' => '1'
    }.freeze
    
    class << self
      # Gibt einen Konfigurationswert zurück
      def get(key)
        plugin_settings[key] || DEFAULT_SETTINGS[key]
      end
      
      # Setzt einen Konfigurationswert
      def set(key, value)
        settings = plugin_settings
        settings[key] = value.to_s
        Setting.plugin_redmine_comment_merger = settings
      end
      
      # Prüft ob Verschiebung zu geschlossenen Issues erlaubt ist
      def allow_move_to_closed_issues?
        get('allow_move_to_closed_issues') == '1'
      end
      
      # Gibt das maximale Alter für verschiebbare Kommentare zurück
      def max_comment_age_days
        get('max_comment_age_days').to_i
      end
      
      # Gibt das Rate-Limit für Verschiebungen pro Stunde zurück
      def rate_limit_moves_per_hour
        get('rate_limit_moves_per_hour').to_i
      end
      
      # Prüft ob ein Grund für die Verschiebung erforderlich ist
      def require_move_reason?
        get('require_move_reason') == '1'
      end
      
      # Prüft ob Benutzer über Verschiebungen benachrichtigt werden sollen
      def notify_users_on_move?
        get('notify_users_on_move') == '1'
      end
      
      # Prüft ob Verschiebungen protokolliert werden sollen
      def log_moves?
        get('log_moves') == '1'
      end
      
      # Setzt alle Einstellungen auf Standardwerte zurück
      def reset_to_defaults!
        Setting.plugin_redmine_comment_merger = DEFAULT_SETTINGS.dup
      end
      
      private
      
      def plugin_settings
        Setting.plugin_redmine_comment_merger || {}
      end
    end
  end
end