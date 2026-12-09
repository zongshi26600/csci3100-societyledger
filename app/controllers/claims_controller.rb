class ClaimsController < ApplicationController
  before_action :load_claim, except: %i[index new create]
  rescue_from Claim::RuleError do |error|
    flash.now[:alert] = error.message
    render :show, status: 422
  end

  def index
    @claims = current_membership.visible_claims.includes(membership: :user).order(created_at: :desc, id: :desc)
    @counts = @claims.unscope(:order).group(:status).count
    @claims = @claims.where(status: params[:status]) if Claim::STATES.include?(params[:status])
    if params[:q].present?
      query = Claim.sanitize_sql_like(params[:q].to_s.strip)
      @claims = @claims.where("claims.description ILIKE ?", "%#{query}%")
    end
  end

  def show; end

  def receipt; end

  def new
    @claim = current_membership.claims.new
  end

  def create
    @claim = current_membership.claims.new(claim_params)
    if @claim.save
      redirect_to @claim, notice: "Claim submitted.", status: :see_other
    else
      render :new, status: 422
    end
  end

  def edit
    raise Claim::PermissionError unless current_membership == @claim.membership
    raise Claim::RuleError, "Only rejected claims can be revised." unless @claim.status == "rejected"
  end

  def update
    @claim.revise!(current_membership, claim_params.to_h)
    redirect_to @claim, notice: "Revision saved. Check it and resubmit for review.", status: :see_other
  rescue ActiveRecord::RecordInvalid
    render :edit, status: 422
  end

  def approve
    @claim.approve!(current_membership)
    redirect_to @claim, notice: "Approved and recorded in the budget.", status: :see_other
  end

  def reject
    @claim.reject!(current_membership, params[:reason])
    redirect_to @claim, notice: "Claim returned to its owner.", status: :see_other
  end

  def resubmit
    @claim.resubmit!(current_membership)
    redirect_to @claim, notice: "Claim resubmitted for review.", status: :see_other
  end

  private

  def claim_params
    params.expect(claim: %i[description amount receipt_key])
  end

  def load_claim
    @claim = current_membership.visible_claims.find(params[:id])
  end
end
