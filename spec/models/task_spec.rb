require "rails_helper"

RSpec.describe Task, type: :model do
  it "requires a valid status" do
    task = build(:task, status: "invalid")
    expect(task).not_to be_valid
    expect(task.errors[:status]).to be_present
  end

  it "returns overdue tasks" do
    overdue = create(:task, due_date: 2.days.ago.to_date, status: "open")
    create(:task, due_date: 2.days.ago.to_date, status: "done")
    expect(Task.overdue).to include(overdue)
  end
end
