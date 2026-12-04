# Builds a small, deterministic household for demonstrating the Zakat feature.
#
#   bin/rails zakat:demo
#
# Sign in as amina@zakat.demo / Password1! (owner of most accounts) or
# omar@zakat.demo / Password1! (a second member with his own Zakat).
namespace :zakat do
  desc "Create a demo household with two years of history for the Zakat page"
  task demo: :environment do
    today = Date.current
    start = today - 730

    Family.where(name: "Zakat Demo").find_each(&:destroy)
    family = Family.create!(name: "Zakat Demo", currency: "ILS", locale: "en", country: "PS", timezone: "Asia/Hebron")
    family.start_subscription!(Demo::Generator::DEMO_STRIPE_SUBSCRIPTION_ID) unless Rails.application.config.app_mode.self_hosted?
    amina = family.users.create!(email: "amina@zakat.demo", password: "Password1!", first_name: "Amina", last_name: "Saleh",
                                 role: :admin, onboarded_at: Time.current)
    omar = family.users.create!(email: "omar@zakat.demo", password: "Password1!", first_name: "Omar", last_name: "Saleh",
                                role: :member, onboarded_at: Time.current)

    account = ->(owner, name, accountable, opening, subtype: nil) do
      accountable.subtype = subtype if subtype && accountable.respond_to?(:subtype=)
      acc = family.accounts.create!(name: name, owner: owner, currency: "ILS", balance: opening, accountable: accountable, status: "active")
      acc.entries.create!(name: "Opening balance", date: start, amount: opening, currency: "ILS", entryable: Valuation.new(kind: "opening_anchor"))
      acc
    end

    checking = account.call(amina, "Bank of Palestine — Current", Depository.new, 18_000)
    savings = account.call(amina, "Savings", Depository.new, 30_000)
    gold = account.call(amina, "Gold coins (savings)", OtherAsset.new, 14_000)
    jewelry = account.call(amina, "Wedding jewelry", OtherAsset.new, 16_000)
    brokerage = account.call(amina, "Brokerage", Investment.new, 25_000, subtype: "brokerage")
    pension = account.call(amina, "Pension fund", Investment.new, 40_000, subtype: "workplace_pension_uk")
    account.call(amina, "Car", Vehicle.new, 55_000)
    card = account.call(amina, "Visa card", CreditCard.new, 0)
    loan = account.call(amina, "Car loan", Loan.new, 30_000)
    account.call(omar, "Omar — Current", Depository.new, 9_000)

    # Two years of salary and spending, so balances change month by month.
    (0...24).each do |m|
      day = start + 15 + m * 30
      break if day > today

      checking.entries.create!(name: "Salary", date: day, amount: -7_500, currency: "ILS", entryable: Transaction.new)
      checking.entries.create!(name: "Rent and bills", date: day + 3, amount: 4_200, currency: "ILS", entryable: Transaction.new)
      checking.entries.create!(name: "Groceries", date: day + 10, amount: 1_600, currency: "ILS", entryable: Transaction.new)
      card.entries.create!(name: "Card spending", date: day + 5, amount: 900, currency: "ILS", entryable: Transaction.new)
      card.entries.create!(name: "Card repayment", date: day + 20, amount: -800, currency: "ILS", entryable: Transaction.new)
      loan.entries.create!(name: "Loan payment", date: day + 1, amount: -900, currency: "ILS", entryable: Transaction.new)
    end
    savings.entries.create!(name: "Gift from family", date: today - 200, amount: -6_000, currency: "ILS", entryable: Transaction.new)
    brokerage.entries.create!(name: "Market value", date: today - 30, amount: 31_000, currency: "ILS", entryable: Valuation.new(kind: "reconciliation"))

    # How each account is used (the rest fall back to their type's default).
    gold.create_zakat_account_setting!(usage: "gold_savings")
    jewelry.create_zakat_account_setting!(usage: "gold_jewelry")
    loan.create_zakat_account_setting!(annual_due_amount: 10_800)

    # A monthly gold price in ILS per gram for the two years (illustrative,
    # rising from about 230 to 390). Use "Fetch a year of prices" for live data.
    (0..24).each do |m|
      date = [ start + m * 30, today ].min
      price = 230 + (160.0 * m / 24).round
      family.zakat_metal_prices.create!(metal: "gold", date: date, currency: "ILS", price_per_gram: price, source: "manual")
      family.zakat_metal_prices.create!(metal: "silver", date: date, currency: "ILS", price_per_gram: (price / 85.0).round(2), source: "manual")
    end

    family.accounts.find_each do |acc|
      Balance::Materializer.new(acc, strategy: :forward).materialize_balances
    end

    result = Zakat::Calculator.new(user: amina).result
    puts "Zakat demo ready. amina@zakat.demo / Password1!  —  status: #{result.status}, net: #{result.net_wealth.round(2)}, due: #{result.amount_due.inspect}"
    puts "omar@zakat.demo / Password1!  —  status: #{Zakat::Calculator.new(user: omar).result.status}"
  end
end
