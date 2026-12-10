require "rails_helper"

RSpec.describe ApplicationHelper, type: :helper do
  describe "#pagination_series" do
    it "affiche toutes les pages quand il y en a peu" do
      expect(helper.pagination_series(3, 5)).to eq([ 1, 2, 3, 4, 5 ])
    end

    it "garde la première, la dernière et les voisines de la page courante" do
      expect(helper.pagination_series(1, 20)).to eq([ 1, 2, :gap, 20 ])
      expect(helper.pagination_series(10, 20)).to eq([ 1, :gap, 9, 10, 11, :gap, 20 ])
      expect(helper.pagination_series(20, 20)).to eq([ 1, :gap, 19, 20 ])
    end
  end
end
