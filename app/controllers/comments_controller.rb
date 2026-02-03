class CommentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_task, only: %i[new create]
  before_action :set_comment, only: %i[edit update destroy]

  def new
    @comment = @task.comments.new
    authorize @comment
  end

  def create
    @comment = @task.comments.new(comment_params)
    @comment.user = current_user
    authorize @comment

    if @comment.save
      redirect_to @task, notice: "Comment added"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @comment
  end

  def update
    authorize @comment

    if @comment.update(comment_params)
      redirect_to @comment.task, notice: "Comment updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @comment
    task = @comment.task
    @comment.destroy
    redirect_to task, notice: "Comment deleted"
  end

  private

  def set_task
    @task = Task.find(params[:task_id])
  end

  def set_comment
    @comment = Comment.find(params[:id])
  end

  def comment_params
    params.require(:comment).permit(:body)
  end
end
