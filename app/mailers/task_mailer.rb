class TaskMailer < ApplicationMailer
  def assignment_email
    @task = params[:task]
    @user = @task.user
    mail(to: @user.email, subject: "New task assigned: #{@task.title}")
  end
end
