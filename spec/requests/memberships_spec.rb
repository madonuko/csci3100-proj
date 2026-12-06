require "rails_helper"

RSpec.describe "Society membership management", type: :request do
  let(:officer) { create_user(email: "officer@example.com", name: "Officer") }
  let(:member) { create_user }
  let(:society) { Society.create!(name: "Own society") }
  let!(:officer_membership) { society.memberships.create!(user: officer, role: :officer) }

  before { sign_in(officer) }

  it "adds registered users by normalized email" do
    member
    expect do
      post society_memberships_path(society), params: {
        membership: { email: " MEMBER@EXAMPLE.COM ", role: "member" }
      }
    end.to change(Membership, :count).by(1)
    expect(response).to redirect_to(society_path(society))
    expect(society.memberships.find_by!(user: member)).to be_member
  end

  it "allows officers to appoint other officers" do
    member
    post society_memberships_path(society), params: {
      membership: { email: member.email, role: "officer" }
    }
    expect(society.memberships.find_by!(user: member)).to be_officer
  end

  it "rejects unknown users invalid roles and duplicate memberships" do
    member
    [
      { email: "unknown@example.com", role: "member" },
      { email: member.email, role: "admin" },
      { email: officer.email, role: "member" }
    ].each do |attributes|
      expect do
        post society_memberships_path(society), params: { membership: attributes }
      end.not_to change(Membership, :count)
      expect(response).to redirect_to(society_path(society))
    end
  end

  it "updates only the role without allowing identity or society reassignment" do
    membership = society.memberships.create!(user: member)
    other_society = Society.create!(name: "Other society")
    patch society_membership_path(society, membership), params: {
      membership: { role: "officer", user_id: officer.id, society_id: other_society.id }
    }
    expect(response).to redirect_to(society_path(society))
    expect(membership.reload).to be_officer
    expect(membership.user).to eq(member)
    expect(membership.society).to eq(society)
  end

  it "prevents ordinary members from managing memberships" do
    membership = society.memberships.create!(user: member)
    delete session_path
    sign_in(member)
    expect do
      post society_memberships_path(society), params: { membership: { email: officer.email } }
      expect(response).to have_http_status(:not_found)
      patch society_membership_path(society, membership), params: { membership: { role: "officer" } }
      expect(response).to have_http_status(:not_found)
      delete society_membership_path(society, officer_membership)
      expect(response).to have_http_status(:not_found)
    end.not_to change(Membership, :count)
    expect(membership.reload).to be_member
  end

  it "prevents officers from managing another society" do
    other_society = Society.create!(name: "Other society")
    other_membership = other_society.memberships.create!(user: member)
    post society_memberships_path(other_society), params: { membership: { email: officer.email } }
    expect(response).to have_http_status(:not_found)
    patch society_membership_path(other_society, other_membership), params: { membership: { role: "officer" } }
    expect(response).to have_http_status(:not_found)
    delete society_membership_path(other_society, other_membership)
    expect(response).to have_http_status(:not_found)
    expect(other_membership.reload).to be_member
  end

  it "prevents foreign membership ids from being used under an authorised society" do
    other_society = Society.create!(name: "Other society")
    foreign_membership = other_society.memberships.create!(user: member)
    patch society_membership_path(society, foreign_membership), params: { membership: { role: "officer" } }
    expect(response).to have_http_status(:not_found)
    delete society_membership_path(society, foreign_membership)
    expect(response).to have_http_status(:not_found)
    expect(foreign_membership.reload).to be_member
  end

  it "keeps at least one officer in a society" do
    patch society_membership_path(society, officer_membership), params: { membership: { role: "member" } }
    expect(response).to redirect_to(society_path(society))
    expect(officer_membership.reload).to be_officer
    expect { delete society_membership_path(society, officer_membership) }.not_to change(Membership, :count)
    follow_redirect!
    expect(response.body).to include("last officer")
  end

  it "allows an officer to step down after appointing a replacement" do
    society.memberships.create!(user: member, role: :officer)
    patch society_membership_path(society, officer_membership), params: { membership: { role: "member" } }
    expect(officer_membership.reload).to be_member
    post society_memberships_path(society), params: { membership: { email: officer.email } }
    expect(response).to have_http_status(:not_found)
  end

  it "removes members without claim history" do
    membership = society.memberships.create!(user: member)
    expect { delete society_membership_path(society, membership) }.to change(Membership, :count).by(-1)
    expect(response).to redirect_to(society_path(society))
  end

  it "preserves memberships with claim history" do
    membership = society.memberships.create!(user: member)
    claim = society.expense_claims.new(submitter: membership, description: "Supplies", amount_cents: 100)
    claim.receipts.attach(io: StringIO.new("Fictional receipt"), filename: "receipt.txt")
    claim.save!
    expect { delete society_membership_path(society, membership) }.not_to change(Membership, :count)
    expect(claim.reload.submitter).to eq(membership)
    follow_redirect!
    expect(response.body).to include("Cannot delete record")
  end

  it "requires authentication for all membership writes" do
    delete session_path
    post society_memberships_path(society), params: { membership: { email: member.email } }
    expect(response).to redirect_to(new_session_path)
    patch society_membership_path(society, officer_membership), params: { membership: { role: "member" } }
    expect(response).to redirect_to(new_session_path)
    delete society_membership_path(society, officer_membership)
    expect(response).to redirect_to(new_session_path)
  end
end
