class ZakatController < ApplicationController
  def show
    @result = Zakat::Calculator.new(user: Current.user).result
  end
end
