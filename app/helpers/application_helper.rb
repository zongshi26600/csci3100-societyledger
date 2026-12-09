module ApplicationHelper
  def money(cents)
    number_to_currency(BigDecimal(cents.to_s) / 100, unit: "HK$ ", precision: 2)
  end

  def reference(claim)
    format("CL-%04d", claim.id)
  end
end
