# Redmine Comment Merger Plugin

Ein umfassendes Plugin für Redmine, das es ermöglicht, Kommentare zwischen verschiedenen Tickets zu verschieben. Das Plugin bietet eine benutzerfreundliche Oberfläche mit Modal-Dialogen und umfassende Berechtigungsverwaltung.

## Features

- **Kommentar-Verschiebung**: Verschieben von Kommentaren zwischen beliebigen Tickets
- **Benutzerfreundliche UI**: 3-Punkte-Menü bei jedem Kommentar mit Modal-Dialog
- **Berechtigungssystem**: Granulare Kontrolle über Verschiebungsberechtigungen
- **Audit-Trail**: Vollständige Nachverfolgung aller Verschiebungen
- **Validierung**: Umfassende Validierung von Verschiebungsanfragen
- **Mehrsprachigkeit**: Unterstützung für Deutsch und Englisch
- **AJAX-Integration**: Nahtlose Integration ohne Seitenneuladen

## Installation

### Voraussetzungen
- Redmine 4.0 oder höher
- Ruby 2.6 oder höher

### Installationsschritte

1. **Plugin herunterladen**:
   ```bash
   cd /path/to/redmine/plugins
   git clone https://github.com/your-repo/redmine_comment_merger.git
   ```

2. **Abhängigkeiten installieren**:
   ```bash
   cd /path/to/redmine
   bundle install
   ```

3. **Plugin-Migration ausführen** (falls vorhanden):
   ```bash
   bundle exec rake redmine:plugins:migrate RAILS_ENV=production
   ```

4. **Redmine neustarten**:
   ```bash
   sudo systemctl restart redmine
   # oder
   touch tmp/restart.txt
   ```

5. **Plugin aktivieren**:
   - Als Administrator in Redmine einloggen
   - Zu "Administration" → "Projekte" → Projekt auswählen → "Module" gehen
   - "Comment Mover" aktivieren

## Konfiguration

### Berechtigungen

Das Plugin fügt folgende Berechtigung hinzu:
- **Kommentare verschieben** (`move_comments`): Erlaubt das Verschieben von Kommentaren

So weisen Sie die Berechtigung zu:
1. "Administration" → "Rollen und Berechtigungen"
2. Rolle auswählen
3. Unter "Ticket-Verfolgung" die Berechtigung "Kommentare verschieben" aktivieren

### Plugin-Einstellungen

Das Plugin kann über die Datei `lib/redmine_comment_merger/configuration.rb` konfiguriert werden:

```ruby
# Beispiel-Konfiguration
RedmineCommentMerger::Configuration.set(:allow_move_to_closed_issues, false)
RedmineCommentMerger::Configuration.set(:max_comment_age_days, 30)
RedmineCommentMerger::Configuration.set(:rate_limit_per_hour, 10)
```

Verfügbare Optionen:
- `allow_move_to_closed_issues`: Verschiebung zu geschlossenen Tickets erlauben (Standard: false)
- `max_comment_age_days`: Maximales Alter von Kommentaren für Verschiebung in Tagen (Standard: nil)
- `rate_limit_per_hour`: Maximale Anzahl Verschiebungen pro Stunde pro Benutzer (Standard: nil)
- `require_move_reason`: Grund für Verschiebung erforderlich (Standard: false)
- `notify_users`: Benutzer über Verschiebungen benachrichtigen (Standard: true)
- `log_moves`: Verschiebungen protokollieren (Standard: true)

## Verwendung

### Kommentar verschieben

1. **Kommentar auswählen**: Gehen Sie zu einem Ticket mit Kommentaren
2. **3-Punkte-Menü**: Klicken Sie auf das 3-Punkte-Menü (⋮) neben dem gewünschten Kommentar
3. **"Verschieben" wählen**: Wählen Sie "Kommentar verschieben" aus dem Menü
4. **Ziel-Ticket eingeben**: Geben Sie die ID des Ziel-Tickets ein
5. **Verschiebung bestätigen**: Klicken Sie auf "Verschieben"

### Was passiert bei einer Verschiebung?

1. **Original-Kommentar**: Wird mit einem Hinweis "Kommentar verschoben zu Ticket #XXX" ersetzt
2. **Neuer Kommentar**: Wird im Ziel-Ticket erstellt mit dem ursprünglichen Inhalt
3. **Metadaten**: Ursprünglicher Autor und Zeitstempel werden beibehalten
4. **Audit-Trail**: Beide Tickets erhalten Einträge über die Verschiebung

## API

### Controller-Endpunkte

```
GET  /projects/:project_id/issues/:issue_id/journals/:journal_id/show_move_form
POST /projects/:project_id/issues/:issue_id/journals/:journal_id/move
```

### Parameter für Verschiebung

```json
{
  "target_issue_id": 123,
  "reason": "Optional: Grund für die Verschiebung"
}
```

### Antwort-Format

```json
{
  "success": true,
  "message": "Kommentar erfolgreich verschoben",
  "target_issue_id": 123,
  "journal_id": 456
}
```

## Entwicklung

### Projektstruktur

```
redmine_comment_merger/
├── app/
│   ├── controllers/
│   │   └── comment_mover_controller.rb
│   ├── helpers/
│   │   └── comment_mover_helper.rb
│   └── views/
│       └── comment_mover/
│           └── _move_form.html.erb
├── assets/
│   ├── javascripts/
│   │   └── comment_mover.js
│   └── stylesheets/
│       └── comment_mover.css
├── config/
│   ├── locales/
│   │   ├── de.yml
│   │   └── en.yml
│   └── routes.rb
├── lib/
│   └── redmine_comment_merger/
│       ├── configuration.rb
│       ├── hooks/
│       │   └── view_hooks.rb
│       ├── patches/
│       │   ├── issues_controller_patch.rb
│       │   └── journal_patch.rb
│       └── validators/
│           └── comment_move_validator.rb
├── test/
│   ├── functional/
│   ├── integration/
│   ├── unit/
│   └── test_helper.rb
├── Gemfile
├── init.rb
└── README.md
```

### Tests ausführen

```bash
# Alle Tests
bundle exec rake test:plugins:redmine_comment_merger

# Spezifische Tests
bundle exec ruby -I test test/unit/comment_move_validator_test.rb
bundle exec ruby -I test test/functional/comment_mover_controller_test.rb
bundle exec ruby -I test test/integration/comment_mover_integration_test.rb
```

### Entwicklungsumgebung einrichten

1. **Redmine-Entwicklungsumgebung**: Folgen Sie der offiziellen Redmine-Dokumentation
2. **Plugin-Entwicklung**: Klonen Sie das Repository in das `plugins`-Verzeichnis
3. **Abhängigkeiten**: Führen Sie `bundle install` aus
4. **Tests**: Führen Sie die Tests aus, um sicherzustellen, dass alles funktioniert

## Fehlerbehebung

### Häufige Probleme

**Problem**: Plugin wird nicht angezeigt
- **Lösung**: Überprüfen Sie, ob das Plugin im richtigen Verzeichnis liegt und Redmine neugestartet wurde

**Problem**: Berechtigung "Kommentare verschieben" nicht verfügbar
- **Lösung**: Stellen Sie sicher, dass das Plugin aktiviert ist und die Rolle die entsprechende Berechtigung hat

**Problem**: JavaScript-Fehler in der Konsole
- **Lösung**: Überprüfen Sie, ob die Asset-Dateien korrekt geladen werden

**Problem**: Modal-Dialog öffnet sich nicht
- **Lösung**: Überprüfen Sie die Browser-Konsole auf JavaScript-Fehler

### Debug-Modus

Fügen Sie folgende Zeile in die `config/application.rb` ein:

```ruby
config.log_level = :debug
```

### Logs überprüfen

```bash
tail -f log/production.log | grep CommentMover
```

## Beitragen

1. **Fork** des Repositories erstellen
2. **Feature-Branch** erstellen (`git checkout -b feature/amazing-feature`)
3. **Änderungen committen** (`git commit -m 'Add amazing feature'`)
4. **Branch pushen** (`git push origin feature/amazing-feature`)
5. **Pull Request** erstellen

### Coding-Standards

- Folgen Sie den Ruby-Coding-Standards
- Schreiben Sie Tests für neue Features
- Dokumentieren Sie Ihre Änderungen
- Verwenden Sie aussagekräftige Commit-Messages

## Berechtigungen

Das Plugin fügt eine neue Berechtigung hinzu:
- **Kommentare verschieben**: Erlaubt das Verschieben von Kommentaren zwischen Tickets

Diese Berechtigung kann in der Rollenverwaltung konfiguriert werden.

## Kompatibilität

- Redmine 6.0.0 oder höher
- Ruby 3.0 oder höher
- Rails 7.0 oder höher

## Lizenz

MIT License

## Support

Bei Problemen oder Fragen erstellen Sie bitte ein Issue im GitHub Repository.