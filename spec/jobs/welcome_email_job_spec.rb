require "rails_helper"

RSpec.describe WelcomeEmailJob, type: :job do
  it "sends a welcome email" do
    ActionMailer::Base.deliveries.clear
    user = create(:user)

    expect { described_class.perform_now(user.id) }
      .to change { ActionMailer::Base.deliveries.count }.by(1)
  end
end
