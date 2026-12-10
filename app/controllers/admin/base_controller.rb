# Back-office : réservé aux comptes « admin ».
# Pour les autres, ces pages n'existent pas (404), elles ne sont même pas signalées.
module Admin
  class BaseController < ApplicationController
    before_action { raise ActiveRecord::RecordNotFound unless Current.user.admin? }
  end
end
