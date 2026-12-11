module DemoData
  PASSWORD = "demo-password-2026"
  SOCIETIES = {
    "computer" => "Demo Computer Society",
    "music" => "Demo Music Society"
  }.freeze

  def self.load!
    Society.transaction do
      SOCIETIES.each do |key, name|
        next if Society.exists?(name: name)

        officer = find_account(key, "officer")
        member = find_account(key, "member")
        society = Society.create!(name: name, remaining_budget_cents: 100_000)
        officer_membership = society.memberships.create!(user: officer, role: :officer)
        member_membership = society.memberships.create!(user: member, role: :member)

        approved = create_claim(society, member_membership, key, "Approved event supplies", 5_000)
        approved.approve!(officer: officer_membership)
        create_claim(society, member_membership, key, "Conference supplies", 2_500)
        rejected = create_claim(society, member_membership, key, "Rejected duplicate expense", 1_500)
        rejected.reject!(officer: officer_membership, note: "This fictional expense duplicates another claim.")
        revision = create_claim(society, member_membership, key, "Receipt needs clarification", 3_000)
        revision.request_revisions!(officer: officer_membership, note: "Please clarify the fictional receipt.")
        create_claim(society, officer_membership, key, "Officer's own expense", 1_000)
        create_claim(society, member_membership, key, "Over-budget purchase", 95_001)
      end
    end
  end

  def self.find_account(key, role)
    User.find_or_create_by!(email: "#{key}.#{role}@example.com") do |user|
      user.name = "#{key.capitalize} #{role.capitalize}"
      user.password = PASSWORD
      user.password_confirmation = PASSWORD
    end
  end
  private_class_method :find_account

  def self.create_claim(society, submitter, key, description, amount_cents)
    claim = society.expense_claims.new(submitter: submitter, description: description, amount_cents: amount_cents)
    receipt = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new("COURSE DEMONSTRATION ONLY\nFictional receipt: #{description}\nAmount: #{amount_cents} cents\n"),
      filename: "#{key}-#{description.parameterize}.txt",
      content_type: "text/plain"
    )
    claim.receipts.attach(receipt)
    claim.save!
    claim
  end
  private_class_method :create_claim
end
