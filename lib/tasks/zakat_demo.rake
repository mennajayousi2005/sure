# Builds a small, deterministic household for demonstrating the Zakat feature.
#
#   bin/rails zakat:demo
#
# Sign in as majdi@zakat.demo / Password1! (owner of most accounts) or
# mais@zakat.demo / Password1! (a second member with her own Zakat).
# Account and transaction names are in Arabic, for showing the Arabic pages.
namespace :zakat do
  desc "Create a demo household with two years of history for the Zakat page"
  task demo: :environment do
    today = Date.current
    start = today - 730

    Family.where(name: [ "Zakat Demo", "عائلة مجدي جيوسي" ]).find_each(&:destroy)
    family = Family.create!(name: "عائلة مجدي جيوسي", currency: "ILS", locale: "en", country: "PS", timezone: "Asia/Hebron")
    family.start_subscription!(Demo::Generator::DEMO_STRIPE_SUBSCRIPTION_ID) unless Rails.application.config.app_mode.self_hosted?
    majdi = family.users.create!(email: "majdi@zakat.demo", password: "Password1!", first_name: "مجدي", last_name: "جيوسي",
                                 role: :admin, onboarded_at: Time.current)
    mais = family.users.create!(email: "mais@zakat.demo", password: "Password1!", first_name: "ميس", last_name: "جيوسي",
                                role: :member, onboarded_at: Time.current)

    account = ->(owner, name, accountable, opening, subtype: nil) do
      accountable.subtype = subtype if subtype && accountable.respond_to?(:subtype=)
      acc = family.accounts.create!(name: name, owner: owner, currency: "ILS", balance: opening, accountable: accountable, status: "active")
      acc.entries.create!(name: "رصيد افتتاحي", date: start, amount: opening, currency: "ILS", entryable: Valuation.new(kind: "opening_anchor"))
      acc
    end

    checking = account.call(majdi, "الحساب الجاري (بنك فلسطين)", Depository.new, 18_000)
    savings = account.call(majdi, "حساب التوفير", Depository.new, 30_000)
    gold = account.call(majdi, "ليرات ذهب للادخار", OtherAsset.new, 14_000)
    jewelry = account.call(majdi, "ذهب ميس", OtherAsset.new, 16_000)
    brokerage = account.call(majdi, "محفظة الأسهم", Investment.new, 25_000, subtype: "brokerage")
    pension = account.call(majdi, "صندوق التقاعد", Investment.new, 40_000, subtype: "workplace_pension_uk")
    account.call(majdi, "السيارة", Vehicle.new, 55_000)
    card = account.call(majdi, "بطاقة فيزا", CreditCard.new, 0)
    loan = account.call(majdi, "قرض السيارة", Loan.new, 30_000)
    account.call(mais, "حساب ميس الجاري", Depository.new, 9_000)

    # The children's savings are their own money, so they are left out of
    # Majdi's Zakat (see the exclusion below).
    children = { "منة الله" => 4_000, "محمد" => 3_500, "عبد الرحمن" => 2_500, "آدم" => 1_500, "يوسف" => 1_000 }
    children_accounts = children.map { |name, amount| account.call(majdi, "توفير #{name}", Depository.new, amount) }

    # Two years of salary and spending, so balances change month by month.
    (0...24).each do |m|
      day = start + 15 + m * 30
      break if day > today

      checking.entries.create!(name: "الراتب", date: day, amount: -7_500, currency: "ILS", entryable: Transaction.new)
      checking.entries.create!(name: "الإيجار والفواتير", date: day + 3, amount: 4_200, currency: "ILS", entryable: Transaction.new)
      checking.entries.create!(name: "مشتريات البيت", date: day + 10, amount: 1_600, currency: "ILS", entryable: Transaction.new)
      card.entries.create!(name: "مصاريف البطاقة", date: day + 5, amount: 900, currency: "ILS", entryable: Transaction.new)
      card.entries.create!(name: "سداد البطاقة", date: day + 20, amount: -800, currency: "ILS", entryable: Transaction.new)
      loan.entries.create!(name: "قسط القرض", date: day + 1, amount: -900, currency: "ILS", entryable: Transaction.new)
    end
    savings.entries.create!(name: "هدية من العائلة", date: today - 200, amount: -6_000, currency: "ILS", entryable: Transaction.new)
    brokerage.entries.create!(name: "القيمة السوقية", date: today - 30, amount: 31_000, currency: "ILS", entryable: Valuation.new(kind: "reconciliation"))

    # How each account is used (the rest fall back to their type's default).
    gold.create_zakat_account_setting!(usage: "gold_savings")
    jewelry.create_zakat_account_setting!(usage: "gold_jewelry")
    loan.create_zakat_account_setting!(annual_due_amount: 10_800)
    ZakatSetting.for(majdi).update!(excluded_account_ids: children_accounts.map(&:id))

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

    result = Zakat::Calculator.new(user: majdi).result
    puts "Zakat demo ready. majdi@zakat.demo / Password1!  —  status: #{result.status}, net: #{result.net_wealth.round(2)}, due: #{result.amount_due.inspect}"
    puts "mais@zakat.demo / Password1!  —  status: #{Zakat::Calculator.new(user: mais).result.status}"
  end
end
