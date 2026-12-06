require "rails_helper"

RSpec.describe "Societies", type: :request do
  let(:user) { create_user }

  before { sign_in(user) }

  it "lists only societies the user belongs to" do
    own_society = Society.create!(name: "Own society")
    other_society = Society.create!(name: "Hidden society")
    own_society.memberships.create!(user: user)
    get societies_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(own_society.name)
    expect(response.body).not_to include(other_society.name)
  end

  it "creates a society and makes only its creator an officer" do
    expect do
      post societies_path, params: {
        society: { name: "New society", remaining_budget_cents: 20_000, user_id: 999 }
      }
    end.to change(Society, :count).by(1).and change(Membership, :count).by(1)
    society = Society.last
    expect(response).to redirect_to(society_path(society))
    expect(society.remaining_budget_cents).to eq(20_000)
    membership = society.memberships.sole
    expect(membership.user).to eq(user)
    expect(membership).to be_officer
  end

  it "renders society creation and rejects invalid budgets atomically" do
    get new_society_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Initial budget in cents")
    expect do
      post societies_path, params: { society: { name: "Invalid society", remaining_budget_cents: -1 } }
    end.not_to change(Society, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.memberships).to be_empty
  end

  it "shows a member their own society without officer controls" do
    society = Society.create!(name: "Own society", remaining_budget_cents: 12_345)
    society.memberships.create!(user: user)
    get society_path(society)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("123.45", user.email)
    expect(response.body).not_to include("Add a member", "membership-actions")
  end

  it "shows officers the membership management forms" do
    society = Society.create!(name: "Own society")
    society.memberships.create!(user: user, role: :officer)
    get society_path(society)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Add a member", "membership-actions", "Registered email")
  end

  it "rejects access to another society" do
    society = Society.create!(name: "Hidden society")
    get society_path(society)
    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include(society.name)
  end
end
