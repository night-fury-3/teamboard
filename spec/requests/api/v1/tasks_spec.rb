require "rails_helper"

RSpec.describe "API V1 Tasks", type: :request do
  let(:user) { create(:user) }
  let(:project) { create(:project, user: user) }
  let(:headers) { { "Authorization" => "Token #{user.api_token}" } }

  it "creates a task under a project" do
    post "/api/v1/projects/#{project.id}/tasks",
         params: { task: { title: "API Task", status: "open" } },
         headers: headers

    expect(response).to have_http_status(:created)
    data = JSON.parse(response.body)
    expect(data["title"]).to eq("API Task")
  end
end
