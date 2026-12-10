require "webmock/rspec"

# Aucun appel réseau réel pendant les tests (seul localhost reste autorisé).
WebMock.disable_net_connect!(allow_localhost: true)
