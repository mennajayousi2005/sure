# The evidence behind each rule, as cited on the Zakat page. IDs match the
# source register in docs/zakat.md (section 15), where each entry has its full
# reference, the claim it supports and how it was checked.
module Zakat::Sources
  Source = Data.define(:key, :ref, :title, :url)

  ALL = [
    Source.new(:abudawud_1573, "S01", "Sunan Abi Dawud 1573 — nisab of 20 dinars / 200 dirhams; no Zakat until a year passes", "https://sunnah.com/abudawud:1573"),
    Source.new(:ibnmajah_1792, "S02", "Sunan Ibn Majah 1792 — no Zakat on wealth until a year passes", "https://sunnah.com/ibnmajah:1792"),
    Source.new(:abudawud_1563, "S03", "Sunan Abi Dawud 1563 — Zakat asked about on worn gold bangles", "https://sunnah.com/abudawud:1563"),
    Source.new(:muwatta_jewelry, "S04", "al-Muwatta', Book of Zakat — Aisha and Ibn Umar paid no Zakat on worn jewelry", "https://sunnah.com/urn/505900"),
    Source.new(:muwatta_debts, "S05", "al-Muwatta', Book of Zakat — Uthman: settle your debts, then pay Zakat on the rest", "https://sunnah.com/urn/505960"),
    Source.new(:bukhari_1464, "S06", "Sahih al-Bukhari 1464 — no Zakat on a Muslim's horse or slave (personal use)", "https://sunnah.com/bukhari:1464"),
    Source.new(:dorar_trade_goods, "S08", "Dorar al-Saniyya — consensus that trade goods are zakatable after a hawl", "https://dorar.net/feqhia/2180"),
    Source.new(:jordan_854, "S09", "General Iftaa' Department of Jordan, Fatwa 854 — gold nisab of 85 g", "https://www.aliftaa.jo/en-fatwas/854"),
    Source.new(:dorar_silver_nisab, "S10", "Dorar al-Saniyya — silver nisab of 595 g", "https://dorar.net/feqhia/2153"),
    Source.new(:qaradawi_paper_money, "S12", "al-Qaradawi, Fiqh al-Zakah vol. I, ch. 3 — Zakat on paper money", "https://www.islamicstudies.info/literature/fiqhalzakah_vol1.pdf"),
    Source.new(:aaoifi_35, "S15", "AAOIFI Shari'ah Standard No. 35 — 2.577% for a solar year; liabilities due within the year", "https://islamicmarkets.com/publications/zakah-scope-of-standard"),
    Source.new(:nzf_solar, "S16", "National Zakat Foundation — using a solar year at 2.577%", "https://nzf.org.uk/knowledge/can-a-solar-year-be-used-for-zakat-calculation/"),
    Source.new(:dorar_lunar_hawl, "S18", "Dorar al-Saniyya — the hawl is a lunar year", "https://dorar.net/feqhia/2113"),
    Source.new(:jaziri_hawl, "S20", "al-Jaziri, al-Fiqh 'ala al-Madhahib al-Arba'a — nisab at both ends of the year (Hanafi); acquired wealth", "https://shamela.ws/book/9849/537"),
    Source.new(:nawawi_hawl, "S19", "al-Nawawi, al-Majmu' — the majority require nisab for the whole year", "https://ablibrary.net/book_content/b/3952/20?lang=ar"),
    Source.new(:dar_alifta_debts, "S21", "Egyptian Dar al-Iftaa, Fatwa 5341 — positions of the schools on deducting debts", "https://www.dar-alifta.org/ar/fatwa/details/15928"),
    Source.new(:dorar_jewelry, "S22", "Dorar al-Saniyya — Zakat on jewelry: Hanafi obligation vs the majority's exemption", "https://dorar.net/feqhia/2134"),
    Source.new(:iifa_28, "S23", "International Islamic Fiqh Academy, Resolution 28 (3/4) — Zakat on company shares", "https://iifa-aifi.org/en/32294.html"),
    Source.new(:iifa_121, "S24", "International Islamic Fiqh Academy, Resolution 121 — shares held for their income", "https://iifa-aifi.org/en/32840.html"),
    Source.new(:amja_401k, "S25", "AMJA Fatwa 23284 — Zakat on a 401(k): what can be withdrawn after penalty and tax", "https://amjaonline.org/fatwa/en/23284/zakat-and-the-401k-retirement-plan"),
    Source.new(:zfa_retirement, "S26", "Zakat Foundation of America — Zakat on 401(k) plans and IRAs", "https://www.zakat.org/is-zakat-owed-on-401k-plans-and-individual-retirement-accounts-ira"),
    Source.new(:perlis_bitcoin, "S27", "Perlis State Fatwa Committee — Bitcoin is zakatable", "https://muftiperlis.gov.my/index.php/fatwa-insights/islamic-finance/1471-fatwa-concerning-zakat-on-bitcoin-btc-digital-asset"),
    Source.new(:nzf_bitcoin, "S28", "National Zakat Foundation — Zakat on Bitcoin", "https://nzf.org.uk/news/is-there-a-zakat-levy-on-ones-bitcoin-holdings/"),
    Source.new(:jordan_3279, "S29", "General Iftaa' Department of Jordan, Fatwa 3279 — Zakat on shares depends on their kind", "https://aliftaa.jo/research-fatwas/3279"),
    Source.new(:kasani_depletion, "S32", "al-Kasani, Bada'i al-Sana'i — losing all the wealth ends the Hanafi year", "https://ablibrary.net/book_content/b/1879/16"),
    Source.new(:iifa_2, "S34", "International Islamic Fiqh Academy, Resolution 2 (2/2) — rented property itself is not zakatable", "https://iifa-aifi.org/en/32196.html"),
    Source.new(:dar_alifta_talfiq, "S38", "Egyptian Dar al-Iftaa — following different schools in separate issues is not talfiq; conditions for talfiq", "https://www.dar-alifta.org/ar/fatwaresearch/details/2393"),
    Source.new(:iifa_70, "S39", "International Islamic Fiqh Academy, Resolution 70 (1/8) — taking concessions only with need, not mere desire", "https://iifa-aifi.org/en/32460.html"),
    Source.new(:binbaz_early, "S40", "Ibn Baz, Majmu' Fatawa 14/138 — Zakat on all savings at the first month's anniversary, paid early for the rest", "https://binbaz.org.sa/fatwas/5785"),
    Source.new(:iifa_21, "S41", "International Islamic Fiqh Academy, Resolution 21 (9/3) — paper money takes the rulings of gold and silver money", "https://iifa-aifi.org/en/32270.html")
  ].index_by(&:key).freeze

  def self.for(keys)
    Array(keys).filter_map { |key| ALL[key.to_sym] }
  end
end
