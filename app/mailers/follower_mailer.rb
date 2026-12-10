# Prévient un lecteur qu'une personne qu'il suit a ajouté un livre.
#
#   FollowerMailer.with(book_copy:, follower:).new_book.deliver_later
class FollowerMailer < ApplicationMailer
  def new_book
    @book = params[:book_copy]
    @owner = @book.owner
    @follower = params[:follower]
    mail to: email_address_with_name(@follower.email_address, @follower.full_name),
         subject: t(".subject", name: @owner.first_name, title: @book.title)
  end
end
