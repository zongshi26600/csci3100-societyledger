class ApplicationController < ActionController::Base
  before_action :require_login
  helper_method :current_user, :current_membership
  after_action { response.headers["Cache-Control"] = "no-store" }
  rescue_from ActiveRecord::RecordNotFound do
    render plain: "Record not found in this workspace.", status: :not_found
  end
  rescue_from Claim::PermissionError do
    render plain: "Your membership does not permit this action.", status: :forbidden
  end

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def current_membership
    @current_membership ||= current_user&.memberships&.find_by(id: session[:membership_id])
  end

  def require_login
    redirect_to login_path unless current_membership
  end
end
