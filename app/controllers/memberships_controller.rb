class MembershipsController < ApplicationController
  before_action :require_society_officer
  before_action :set_membership, only: %i[update destroy]

  def create
    attributes = params.expect(membership: %i[email role])
    user = User.find_by(email: attributes[:email].to_s.strip.downcase)
    @membership = @society.memberships.new(user: user, role: attributes[:role].presence || :member)
    if @membership.save
      redirect_to @society, notice: "Member added.", status: :see_other
    else
      redirect_to @society, alert: @membership.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def update
    if @membership.update(params.expect(membership: [ :role ]))
      redirect_to @society, notice: "Membership role updated.", status: :see_other
    else
      redirect_to @society, alert: @membership.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    if @membership.destroy
      redirect_to @society, notice: "Member removed.", status: :see_other
    else
      redirect_to @society, alert: @membership.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def require_society_officer
    membership = current_user.memberships.officer.find_by!(society_id: params[:society_id])
    @society = membership.society
  end

  def set_membership
    @membership = @society.memberships.find(params[:id])
  end
end
