class CommentsController < ApplicationController
  before_action :set_event

  def create
    @comment = @event.comments.build(comment_params.merge(member: current_user.member))

    if @comment.save
      redirect_to edit_event_attendance_path(@event, anchor: "comments"), notice: t(".success", model: Comment.model_name.human)
    else
      redirect_to edit_event_attendance_path(@event), alert: @comment.errors.full_messages.to_sentence
    end
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def comment_params
    params.require(:comment).permit(:body)
  end
end
