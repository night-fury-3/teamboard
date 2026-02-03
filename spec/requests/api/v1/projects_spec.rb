require "rails_helper"

RSpec.describe "API V1 Projects", type: :request do
  let(:user) { create(:user) }
  let(:headers) { { "Authorization" => "Token #{user.api_token}" } }

  it "lists projects" do
    create(:project, user: user, name: "API Project")

    get "/api/v1/projects", headers: headers

    expect(response).to have_http_status(:ok)
    data = JSON.parse(response.body)
    expect(data["projects"].first["name"]).to eq("API Project")
  end

  it "rejects unauthenticated requests" do
    get "/api/v1/projects"
    expect(response).to have_http_status(:unauthorized)
  end
end
