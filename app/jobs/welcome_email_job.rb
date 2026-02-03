class WelcomeEmailJob < ApplicationJob
  queue_as :mailers

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    UserMailer.with(user: user).welcome_email.deliver_now
  end
end
