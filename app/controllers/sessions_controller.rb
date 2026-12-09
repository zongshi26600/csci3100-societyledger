class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create]

  def new
    redirect_to root_path if current_membership
  end

  def create
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)
    membership = user&.memberships&.order(:id)&.first
    if membership
      reset_session
      session[:user_id] = user.id
      session[:membership_id] = membership.id
      redirect_to root_path, status: :see_other
    else
      flash.now[:alert] = "Email or password was incorrect."
      render :new, status: 422
    end
  end

  def switch
    membership = current_user.memberships.find(params[:membership_id])
    session[:membership_id] = membership.id
    redirect_to root_path, status: :see_other
  end

  def destroy
    reset_session
    redirect_to login_path, status: :see_other
  end
end
