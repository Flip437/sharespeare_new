# Envoie un e-mail à chaque lecteur qui suit le propriétaire d'un livre ajouté.
class NotifyFollowersJob < ApplicationJob
  queue_as :default

  def perform(book_copy)
    book_copy.owner.followers.find_each do |follower|
      FollowerMailer.with(book_copy:, follower:).new_book.deliver_later
    end
  end
end
