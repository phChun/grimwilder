# Tells KLIPY a GIF was sent (Klipy.shared), after the message is saved, so
# sending never waits on KLIPY.
class KlipyShareJob < ApplicationJob
  def perform(slug, identity, query)
    Klipy.shared(slug, identity, query:)
  end
end
