# Suivre un lecteur, ou arrêter de le suivre.
class FollowsController < ApplicationController
  before_action { @reader = User.find(params[:reader_id]) }

  def create
    follow = Current.user.follows_given.find_or_initialize_by(followed: @reader)
    if follow.save
      redirect_to reader_path(@reader), notice: t(".success", name: @reader.first_name), status: :see_other
    else
      redirect_to reader_path(@reader), alert: follow.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    Current.user.follows_given.where(followed: @reader).destroy_all
    redirect_to reader_path(@reader), notice: t(".success", name: @reader.first_name), status: :see_other
  end
end
