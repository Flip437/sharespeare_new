class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAILER_FROM", "Sharespeare <ne-pas-repondre@example.com>") }
  layout "mailer"
  helper :mailer
end
