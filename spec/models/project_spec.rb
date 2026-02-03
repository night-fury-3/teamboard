require "rails_helper"

RSpec.describe Project, type: :model do
  it "requires a name" do
    project = build(:project, name: nil)
    expect(project).not_to be_valid
    expect(project.errors[:name]).to be_present
  end

  it "generates a slug on create" do
    project = create(:project, name: "Team Board")
    expect(project.slug).to eq("team-board")
  end
end
