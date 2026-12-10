require "rails_helper"

RSpec.describe "Claim receipts", type: :request do
  let(:member) { create_user }
  let(:officer) { create_user(email: "officer@example.com", name: "Officer") }
  let(:society) { Society.create!(name: "Society", remaining_budget_cents: 10_000) }
  let!(:membership) { society.memberships.create!(user: member) }
  let!(:officer_membership) { society.memberships.create!(user: officer, role: :officer) }
  let!(:claim) do
    claim = society.expense_claims.new(submitter: membership, description: "Supplies", amount_cents: 500)
    claim.receipts.attach(io: StringIO.new("Fictional receipt"), filename: "receipt.txt", content_type: "text/plain")
    claim.save!
    claim
  end
  let(:receipt) { claim.receipts.first }
  let(:receipt_path) { society_expense_claim_receipt_path(society, claim, receipt) }

  it "lets members download their society's receipts as attachments" do
    sign_in(member)
    get receipt_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("Fictional receipt")
    expect(response.headers["Content-Disposition"]).to include("attachment", "receipt.txt")
  end

  it "lets the society's officers download receipts for review" do
    sign_in(officer)
    get society_expense_claim_path(society, claim)
    expect(response.body).to include(receipt_path)
    expect(response.body).not_to include("/rails/active_storage/")
    get receipt_path
    expect(response.body).to eq("Fictional receipt")
  end

  it "requires authentication even when the receipt URL is known" do
    get receipt_path
    expect(response).to redirect_to(new_session_path)
    expect(response.body).not_to include("Fictional receipt")
  end

  it "prevents officers from another society from downloading receipts" do
    foreign_officer = create_user(email: "foreign@example.com")
    foreign_society = Society.create!(name: "Foreign society")
    foreign_society.memberships.create!(user: foreign_officer, role: :officer)
    sign_in(foreign_officer)
    get receipt_path
    expect(response).to have_http_status(:not_found)

    get society_expense_claim_receipt_path(foreign_society, claim, receipt)
    expect(response).to have_http_status(:not_found)
  end

  it "prevents using an attachment from another claim" do
    other_claim = society.expense_claims.new(submitter: membership, description: "Other supplies", amount_cents: 100)
    other_claim.receipts.attach(io: StringIO.new("Other receipt"), filename: "other.txt")
    other_claim.save!
    sign_in(member)
    get society_expense_claim_receipt_path(society, claim, other_claim.receipts.first)
    expect(response).to have_http_status(:not_found)
  end

  it "revokes receipt access when a viewer's membership is removed" do
    viewer = create_user(email: "viewer@example.com")
    viewer_membership = society.memberships.create!(user: viewer)
    sign_in(viewer)
    get receipt_path
    expect(response).to have_http_status(:ok)
    viewer_membership.destroy!
    get receipt_path
    expect(response).to have_http_status(:not_found)
  end

  it "disables public Active Storage download routes" do
    get "/rails/active_storage/blobs/redirect/#{receipt.blob.signed_id}/receipt.txt"
    expect(response).to have_http_status(:not_found)
  end
end
