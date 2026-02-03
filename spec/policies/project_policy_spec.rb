require "rails_helper"

RSpec.describe ProjectPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:owner) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:project) { create(:project, user: owner) }

  it "allows admins to manage projects" do
    expect(policy.new(admin, project)).to permit_actions(%i[show update destroy])
  end

  it "allows owners to manage their projects" do
    expect(policy.new(owner, project)).to permit_actions(%i[show update destroy])
  end

  it "denies other users" do
    other = create(:user)
    expect(policy.new(other, project)).to forbid_actions(%i[show update destroy])
  end
end
