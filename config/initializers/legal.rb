# Informations affichées dans les mentions légales et la politique de confidentialité.
# Le dépôt est public : ces valeurs viennent de l'environnement (secrets Kamal en production).
Rails.application.config.x.legal = ActiveSupport::OrderedOptions.new.tap do |legal|
  legal.editor = ENV.fetch("LEGAL_EDITOR", "[Éditeur à compléter]")
  legal.contact_email = ENV.fetch("LEGAL_CONTACT_EMAIL", "[e-mail de contact à compléter]")
  legal.host = ENV.fetch("LEGAL_HOST", "[Hébergeur, adresse et téléphone à compléter]")
  legal.mail_provider = ENV.fetch("LEGAL_MAIL_PROVIDER", "[Service d'envoi d'e-mails à compléter]")
end
