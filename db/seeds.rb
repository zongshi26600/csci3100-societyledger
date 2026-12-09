# Demonstration accounts only. Re-running seeds preserves decisions and balances.
ApplicationRecord.transaction do
  # Serialize seed calls from simultaneous application instances.
  ApplicationRecord.connection.execute("SELECT pg_advisory_xact_lock(31002026)")
  fern = Society.find_or_create_by!(name: "Fern Society") { |s| s.balance_cents = 240_000 }
  orbit = Society.find_or_create_by!(name: "Orbit Film Club") { |s| s.balance_cents = 180_000 }
  register = lambda do |society, handle, name, role|
    user = User.find_or_create_by!(email: "#{handle}@example.test") do |u|
      u.name = name
      u.password = "SocietyDemo26!"
    end
    society.memberships.find_or_create_by!(user: user) { |m| m.role = role }
  end
  fern_member = register.call(fern, "fern.member", "Rowan Lee", "member")
  fern_officer = register.call(fern, "fern.officer", "Alex Fong", "officer")
  orbit_member = register.call(orbit, "orbit.member", "Robin Lam", "member")
  orbit_officer = register.call(orbit, "orbit.officer", "Sam Ng", "officer")
  orbit.memberships.find_or_create_by!(user: fern_officer.user) { |m| m.role = "member" }

  # A stable seed key survives edits to a sample claim's description.
  [
    [fern_member, "fern-posters", "Plant exchange posters", 4_800, "print", nil],
    [fern_member, "fern-trays", "Seedling trays", 7_200, "supplies", :approve],
    [fern_member, "fern-labels", "Garden labels", 2_550, "supplies", :reject],
    [fern_officer, "fern-fare", "Nursery visit fare", 1_250, "travel", nil],
    [orbit_member, "orbit-ticket", "Screening tickets", 6_000, "print", nil],
    [orbit_member, "orbit-tape", "Projection booth tape", 1_800, "supplies", :approve]
  ].each do |owner, key, description, cents, receipt, decision|
    next if Claim.exists?(seed_key: key)
    claim = owner.claims.create!(seed_key: key, description: description, amount_cents: cents, receipt_key: receipt)
    officer = owner.society == fern ? fern_officer : orbit_officer
    claim.approve!(officer) if decision == :approve
    claim.reject!(officer, "Please check the quantity and revise the amount.") if decision == :reject
  end
end
