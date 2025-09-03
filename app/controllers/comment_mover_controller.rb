class CommentMoverController < ApplicationController
  before_action :find_project, :authorize, :find_journal
  
  def show_move_form
    respond_to do |format|
      format.js { render :partial => 'move_form' }
    end
  end
  
  def move
    target_issue_id = params[:target_issue_id].to_i
    target_issue = Issue.find_by(id: target_issue_id)
    
    # Validierung mit der Validator-Klasse
    validator = RedmineCommentMerger::Validators::CommentMoveValidator.new(@journal, target_issue, User.current)
    
    unless validator.valid?
      render json: { error: validator.error_messages }, status: :unprocessable_entity
      return
    end
    
    # Kommentar verschieben
    begin
      move_journal_to_issue(target_issue)
      
      respond_to do |format|
        format.json { 
          render json: { 
            success: true, 
            message: l(:notice_journal_moved_successfully, :issue_id => target_issue.id),
            redirect_url: issue_path(target_issue)
          }
        }
      end
    rescue => e
      Rails.logger.error "Error moving journal: #{e.message}"
      render json: { error: l(:error_journal_move_failed) }, status: :internal_server_error
    end
  end
  
  private
  
  def find_project
    @issue = Issue.find(params[:issue_id])
    @project = @issue.project
  rescue ActiveRecord::RecordNotFound
    render_404
  end
  
  def find_journal
    @journal = Journal.find(params[:journal_id])
    
    # Prüfen ob Journal zum Issue gehört
    unless @journal.journalized == @issue
      render_404
      return
    end
    
    # Nur Kommentare (nicht Änderungen) können verschoben werden
    unless @journal.notes.present?
      render json: { error: l(:error_only_comments_can_be_moved) }, status: :unprocessable_entity
      return
    end
  rescue ActiveRecord::RecordNotFound
    render_404
  end
  
  def move_journal_to_issue(target_issue)
    ActiveRecord::Base.transaction do
      # Neues Journal für Ziel-Issue erstellen
      new_journal = Journal.new(
        journalized: target_issue,
        user: @journal.user,
        notes: @journal.notes,
        created_on: @journal.created_on,
        private_notes: @journal.private_notes
      )
      
      # Hinweis über Verschiebung hinzufügen
      original_notes = new_journal.notes
      move_info = "\n\n---\n*#{l(:text_moved_from_issue, :issue_id => @issue.id)} #{l(:text_by_user, :user => User.current.name)} #{l(:text_on_date, :date => Time.current.strftime('%d.%m.%Y %H:%M'))}*"
      new_journal.notes = original_notes + move_info
      
      new_journal.save!
      
      # Ursprüngliches Journal mit Verschiebungshinweis aktualisieren
      move_notice = "*#{l(:text_comment_moved_to_issue, :issue_id => target_issue.id)} #{l(:text_by_user, :user => User.current.name)} #{l(:text_on_date, :date => Time.current.strftime('%d.%m.%Y %H:%M'))}*"
      @journal.update!(
        notes: move_notice,
        private_notes: false
      )
      
      # Issue-Aktualisierungsdatum anpassen
      target_issue.touch
      @issue.touch
    end
  end
end