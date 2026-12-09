module ApplicationHelper
  def format_cents(cents)
    number_with_precision(cents / 100.0, precision: 2)
  end
end
