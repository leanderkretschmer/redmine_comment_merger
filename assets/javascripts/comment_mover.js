// Comment Mover JavaScript Funktionalität

// Globale Variablen
var currentJournalId = null;
var currentIssueId = null;
var currentProjectId = null;

// DOM Ready Event
$(document).ready(function() {
  initializeCommentMover();
});

// Initialisierung
function initializeCommentMover() {
  // Event Listener für das Modal-Formular
  $('#move-comment-form').on('submit', function(e) {
    e.preventDefault();
    submitMoveComment();
  });
  
  // Event Listener für das Schließen des Modals mit Escape
  $(document).on('keydown', function(e) {
    if (e.key === 'Escape') {
      closeMoveCommentModal();
    }
  });
  
  // Event Listener für Klicks außerhalb der Kontext-Menüs
  $(document).on('click', function(e) {
    if (!$(e.target).closest('.journal-context-menu').length) {
      $('.context-menu-dropdown').hide();
    }
  });
}

// Zeigt das Modal zum Verschieben eines Kommentars
function showMoveCommentModal(journalId, issueId, projectId, commentText, userName, createdOn) {
  currentJournalId = journalId;
  currentIssueId = issueId;
  currentProjectId = projectId;
  
  // Formular-Felder setzen
  $('#current-journal-id').val(journalId);
  $('#current-issue-id').val(issueId);
  $('#current-project-id').val(projectId);
  $('#target_issue_id').val('');
  
  // Kommentar-Vorschau aktualisieren
  $('#comment-content').html(formatCommentText(commentText));
  $('#comment-meta').html('<small>Von ' + userName + ' am ' + createdOn + '</small>');
  
  // Modal anzeigen
  $('#move-comment-modal').show();
  $('#move-comment-overlay').show();
  
  // Focus auf Eingabefeld setzen
  $('#target_issue_id').focus();
  
  // Alle Kontext-Menüs schließen
  $('.context-menu-dropdown').hide();
}

// Schließt das Modal
function closeMoveCommentModal() {
  $('#move-comment-modal').hide();
  $('#move-comment-overlay').hide();
  
  // Formular zurücksetzen
  $('#move-comment-form')[0].reset();
  currentJournalId = null;
  currentIssueId = null;
  currentProjectId = null;
}

// Sendet die Verschiebungsanfrage
function submitMoveComment() {
  var targetIssueId = $('#target_issue_id').val();
  
  if (!targetIssueId || targetIssueId <= 0) {
    showError('Bitte geben Sie eine gültige Ticket-ID ein.');
    return;
  }
  
  if (targetIssueId == currentIssueId) {
    showError('Das Ziel-Ticket kann nicht das gleiche wie das aktuelle Ticket sein.');
    return;
  }
  
  // Submit-Button deaktivieren
  $('#move-comment-submit').prop('disabled', true).text('Verschiebe...');
  
  // AJAX-Request
  $.ajax({
    url: '/projects/' + currentProjectId + '/issues/' + currentIssueId + '/journals/' + currentJournalId + '/move',
    type: 'POST',
    data: {
      target_issue_id: targetIssueId,
      authenticity_token: $('meta[name="csrf-token"]').attr('content')
    },
    dataType: 'json',
    success: function(response) {
      if (response.success) {
        showSuccess(response.message);
        closeMoveCommentModal();
        
        // Seite nach kurzer Verzögerung neu laden
        setTimeout(function() {
          if (response.redirect_url) {
            window.location.href = response.redirect_url;
          } else {
            window.location.reload();
          }
        }, 1500);
      } else {
        showError(response.error || 'Unbekannter Fehler beim Verschieben des Kommentars.');
      }
    },
    error: function(xhr, status, error) {
      var errorMessage = 'Fehler beim Verschieben des Kommentars.';
      
      if (xhr.responseJSON && xhr.responseJSON.error) {
        errorMessage = xhr.responseJSON.error;
      } else if (xhr.status === 404) {
        errorMessage = 'Ziel-Ticket wurde nicht gefunden.';
      } else if (xhr.status === 403) {
        errorMessage = 'Keine Berechtigung für diese Aktion.';
      }
      
      showError(errorMessage);
    },
    complete: function() {
      // Submit-Button wieder aktivieren
      $('#move-comment-submit').prop('disabled', false).text('Kommentar verschieben');
    }
  });
}

// Zeigt/versteckt das Kontext-Menü für ein Journal
function toggleJournalContextMenu(journalId) {
  var menu = $('#journal-context-menu-' + journalId);
  var isVisible = menu.is(':visible');
  
  // Alle anderen Menüs schließen
  $('.context-menu-dropdown').hide();
  
  // Aktuelles Menü umschalten
  if (!isVisible) {
    menu.show();
  }
}

// Hilfsfunktionen
function formatCommentText(text) {
  if (!text) return '';
  
  // HTML escapen und Zeilenumbrüche in <br> umwandeln
  return $('<div>').text(text).html().replace(/\n/g, '<br>');
}

function showSuccess(message) {
  // Redmine's Flash-Nachrichtensystem verwenden
  if (typeof showFlashMessage === 'function') {
    showFlashMessage('notice', message);
  } else {
    // Fallback: einfaches Alert
    alert(message);
  }
}

function showError(message) {
  // Redmine's Flash-Nachrichtensystem verwenden
  if (typeof showFlashMessage === 'function') {
    showFlashMessage('error', message);
  } else {
    // Fallback: einfaches Alert
    alert('Fehler: ' + message);
  }
}

// Redmine Flash-Nachrichten (falls verfügbar)
function showFlashMessage(type, message) {
  var flashDiv = $('<div>').addClass('flash ' + type).text(message);
  
  // Bestehende Flash-Nachrichten entfernen
  $('#content .flash').remove();
  
  // Neue Nachricht hinzufügen
  $('#content').prepend(flashDiv);
  
  // Nach 5 Sekunden automatisch ausblenden
  setTimeout(function() {
    flashDiv.fadeOut(500, function() {
      $(this).remove();
    });
  }, 5000);
}