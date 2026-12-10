# Mon profil.
#
# Deux formulaires séparés :
# - les informations visibles par les voisins (nom, ville, présentation) ;
# - l'adresse e-mail et le mot de passe, qui demandent le mot de passe actuel.
class ProfilesController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: %i[credentials destroy],
             with: -> { redirect_to edit_profile_path, alert: t("profiles.rate_limited") }

  # Copie distincte de Current.user : un formulaire invalide ne doit pas
  # modifier le nom affiché dans la navigation.
  before_action { @user = User.find(Current.user.id) }

  def edit
  end

  def update
    if @user.update(profile_params)
      redirect_to reader_path(@user), notice: t(".success")
    else
      @failed_form = :profile
      render :edit, status: :unprocessable_entity
    end
  end

  def credentials
    @failed_form = :credentials
    unless @user.authenticate(params.dig(:user, :current_password).to_s)
      @user.errors.add(:base, t(".wrong_password"))
      return render :edit, status: :unprocessable_entity
    end

    attributes = changed_credentials
    if attributes.empty?
      @user.errors.add(:base, t(".nothing_to_change"))
      render :edit, status: :unprocessable_entity
    elsif @user.update(attributes)
      # Un mot de passe changé déconnecte les autres appareils.
      @user.sessions.where.not(id: Current.session.id).destroy_all if attributes.key?(:password)
      redirect_to edit_profile_path, notice: t(".success"), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @failed_form = :destroy
    if !@user.authenticate(params.dig(:user, :current_password).to_s)
      @user.errors.add(:base, t(".wrong_password"))
    elsif @user.ongoing_loans?
      @user.errors.add(:base, t("activerecord.errors.models.user.ongoing_loans"))
    end
    return render :edit, status: :unprocessable_entity if @user.errors.any?

    @user.destroy_account!
    cookies.delete(:session_id)
    redirect_to root_path, notice: t(".success"), status: :see_other
  end

  private

  def profile_params
    params.expect(user: %i[first_name last_name city zip_code description avatar remove_avatar])
  end

  # Seuls les champs remplis comptent ; la confirmation suit toujours le mot de passe.
  def changed_credentials
    attributes = params.expect(user: %i[email_address password password_confirmation]).to_h.symbolize_keys
    attributes.except!(:password, :password_confirmation) if attributes[:password].blank?
    email = User.normalize_value_for(:email_address, attributes[:email_address].to_s)
    attributes.delete(:email_address) if email.blank? || email == @user.email_address
    attributes
  end
end
