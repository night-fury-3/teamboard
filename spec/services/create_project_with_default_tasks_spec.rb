require "rails_helper"

RSpec.describe CreateProjectWithDefaultTasks, type: :service do
  it "creates a project with default tasks" do
    user = create(:user)

    result = described_class.call(
      user: user,
      params: { name: "Service Project", description: "Created in a service" }
    )

    expect(result.success?).to be(true)
    expect(result.value.tasks.count).to eq(3)
  end
end
