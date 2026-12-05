# Zakat in Sure — Research, Jurisprudential Decisions, and Technical Specification

> **Status of this document:** Research, rule decisions and technical description of the Zakat feature as built on branch `feature/zakat` of `mennajayousi2005/sure` for the FTS Hackathon.
> **Implementation status:** every decision below is implemented and covered by tests; see [Section 10](#10-testing-and-validation-strategy) for the test run and [Section 11](#11-supported-and-unsupported-cases) for what is not supported.
> **Revision note:** Source access timestamps are inherited from the team's research draft and are not re-measured here.
> **Research session:** 2026-12-04, Asia/Hebron (UTC+02:00).
> **Authors:** Nada, Menna.

Every technical component in this document carries one of these statuses: **Existing** (verified in the repository), **Implemented** (verified in the current branch), **Tested** (verified by an executed test run), **Proposed** (not yet implemented), **Unsupported** (outside scope), **Pending verification**.
Components marked **Tested** are exercised by the test run recorded in [Section 10.3](#103-verified-results).

> **Quick start.** Open **Zakat** in the sidebar. Click **Settings → Fetch a year of prices** (or type a gold price per gram), check how each account is classified, then return to the Zakat page. To try it with sample data: `bin/rails zakat:demo`, then sign in as `majdi@demo.com` / `12345678` (Majdi Jayousi's household, with Arabic account names; `mays@demo.com` is a second member).

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Research Methodology and Source Verification](#2-research-methodology-and-source-verification)
3. [Islamic and Financial Terminology](#3-islamic-and-financial-terminology)
4. [Decision Summary Matrix](#4-decision-summary-matrix)
5. [Detailed Research and Design Decisions](#5-detailed-research-and-design-decisions)
   - [Choosing rules from different schools](#choosing-rules-from-different-schools)
   - [Decision 1 — Nisab Standard](#decision-1--nisab-standard)
   - [Decision 2 — Hawl Calculation](#decision-2--hawl-calculation)
   - [Decision 3 — Lunar vs. Gregorian Year](#decision-3--lunar-vs-gregorian-year)
   - [Decision 4 — Newly Acquired Wealth](#decision-4--newly-acquired-wealth)
   - [Decision 5 — Deductible Liabilities and Debts](#decision-5--deductible-liabilities-and-debts)
   - [Decision 6 — Personal Gold and Silver Jewelry](#decision-6--personal-gold-and-silver-jewelry)
   - [Decision 7 — Stocks, Investments, and Cryptocurrencies](#decision-7--stocks-investments-and-cryptocurrencies)
   - [Decision 8 — Retirement and Pension Accounts](#decision-8--retirement-and-pension-accounts)
   - [Decision 9 — Real Estate, Vehicles, and Other Assets](#decision-9--real-estate-vehicles-and-other-assets)
   - [Decision 10 — Historical Gold and Silver Prices](#decision-10--historical-gold-and-silver-prices)
   - [Decision 11 — Individual vs. Household Zakat and Authorization](#decision-11--individual-vs-household-zakat-and-authorization)
   - [Decision 12 — Monthly Zakat Breakdown and Planning](#decision-12--monthly-zakat-breakdown-and-planning)
6. [Unified Zakat Calculation Model](#6-unified-zakat-calculation-model)
7. [Technical Architecture and Sure Integration](#7-technical-architecture-and-sure-integration)
8. [Data Model and User Settings](#8-data-model-and-user-settings)
9. [Recalculation and Historical Data](#9-recalculation-and-historical-data)
10. [Testing and Validation Strategy](#10-testing-and-validation-strategy)
11. [Supported and Unsupported Cases](#11-supported-and-unsupported-cases)
12. [Decision Validation and Correction Log](#12-decision-validation-and-correction-log)
13. [Hackathon Requirements Traceability](#13-hackathon-requirements-traceability)
14. [Live Demo and Technical Discussion Guide](#14-live-demo-and-technical-discussion-guide)
15. [Centralized Source Register](#15-centralized-source-register)

---

## 1. Executive Summary

**What the feature does.** Sure already stores every account, transaction and daily balance a user owns. The Zakat feature reads those records and answers four questions for the signed-in user:

1. How much zakatable wealth do I hold today, and which accounts count?
2. Has my wealth reached the nisab, and has a full hawl passed?
3. How much Zakat is due (or expected), and which rule produced each line?
4. How did this picture look month by month over the last year?

**How it is calculated.** Assets are classified per account, liabilities are deducted according to the user's chosen debt policy, the result is compared with a date-specific nisab derived from user-entered gold/silver prices, the hawl is evaluated from Sure's stored daily balances, and the applicable rate (2.5% lunar or 2.577% Gregorian) is applied. Results are computed **at request time** from current data, so adding, editing, deleting or importing any record — including historical ones — changes the result on the next view, after Sure's existing balance sync has run.

**Research approach.** The team drafted 12 decisions. The supplied research records checks against primary hadith collections, recognised fatwa institutions and contemporary standards. Material corrections are recorded in [Section 12](#12-decision-validation-and-correction-log). Where scholars differ, the app exposes a setting and states which opinion the default follows.

**Scope.** Personal Zakat on money-like wealth (cash, bank balances, investments, crypto, gold/silver, trade goods), net of eligible debts. Zakat al-Fitr, livestock, crops, corporate Zakat and unlawful wealth are out of scope ([Section 11](#11-supported-and-unsupported-cases)).

**Guiding principle.** In line with the hackathon brief, the app prefers an explicit "cannot calculate — missing X" status over a confident but unsupported number.

---

## 2. Research Methodology and Source Verification

### 2.1 Source hierarchy

| Tier | Type | Examples used |
|---|---|---|
| 1 | Primary evidence | *Sahih al-Bukhari*, *Sunan Abi Dawud*, *Sunan Ibn Majah*, *al-Muwatta'* |
| 2 | Classical jurisprudence (as accessed) | *al-Fiqh ʿala al-Madhahib al-Arbaʿa* (al-Jaziri); *al-Majmuʿ* (al-Nawawi) via quotation; Dorar al-Saniyya fiqh encyclopedia (which cites classical works with volume/page) |
| 3 | Institutional | General Iftaa' Department of Jordan; Egyptian Dar al-Iftaa; International Islamic Fiqh Academy (IIFA); AMJA; Perlis State Fatwa Committee |
| 4 | Contemporary standards and practice | AAOIFI Shari'ah Standard No. 35; National Zakat Foundation (UK); Zakat Foundation of America; al-Qaradawi, *Fiqh al-Zakah* |

### 2.2 Verification procedure

The supplied research records source checks. This edition retains the reported references and distinguishes direct evidence, secondary material and product assumptions; it does not certify a new independent check of every source. The evidence categories used in [Section 15](#15-centralized-source-register) are:

- **Verified** — the claim was read on the cited page (directly or via the page's indexed text).
- **Partially verified** — the source exists and the claim was confirmed through a secondary transcription or quotation, or only part of the claim could be confirmed.
- **Unverified** — cited by the original design images but not accessed; **not used as evidence**.

### 2.3 Known limitations of the research

Where direct evidence is unavailable, the adopted behavior is a product assumption or design choice, not an assertion of scholarly majority or consensus. Such assumptions are disclosed to users and do not constitute independent religious rulings.

- **AAOIFI Shari'ah Standard No. 35** is behind a member login. Its public page confirms the standard exists and that its scope is the Zakah base of **Islamic financial institutions** [S14]. Clauses quoted here come from a public transcription [S15] and are marked *partially verified*. Clause numbers cited in the original images (e.g. "3/2/4") **could not be verified** and are not repeated as fact.
- Classical works named in the images (*Bada'i al-Sana'i*, *Radd al-Muhtar*, *al-Mughni*) were **not accessed directly**. Madhhab positions are documented through sources that quote them (al-Jaziri [S20], Dorar [S08][S22], al-Nawawi as quoted in [S19]).
- Access times are recorded to the minute in Asia/Hebron time (UTC+02:00).

---

## 3. Islamic and Financial Terminology

| Term | Definition used in this document |
|---|---|
| **Zakat** | An obligatory annual payment of a fixed share of qualifying wealth, due when its conditions are met. |
| **Nisab** | The minimum threshold of wealth: 20 dinars of gold or 200 dirhams of silver [S01], expressed today as grams of metal × price per gram. |
| **Hawl** | A full lunar year of ownership of the nisab [S01][S02][S18]. |
| **Zakatable wealth** | Wealth subject to Zakat: cash and deposits, gold and silver, trade goods, and assets treated like them. |
| **Net zakatable wealth** | Zakatable assets minus liabilities deductible under the selected debt policy, floored at zero. |
| **Complete ownership (*milk tamm*)** | Ownership with the ability to dispose of the asset; a condition for Zakat. Restricted retirement funds are evaluated against it ([Decision 8](#decision-8--retirement-and-pension-accounts)). |
| **Newly acquired wealth (*mal mustafad*)** | Wealth acquired during the hawl (salary, gift, inheritance) other than growth of existing capital. |
| **Trade goods (*ʿurud al-tijara*)** | Assets acquired with the intention of resale for profit. |
| **Zakat date** | The single annual date on which the user evaluates and pays Zakat. |
| **Confirmed Zakat due** | Zakat for which nisab, hawl and data completeness are all satisfied. |
| **Expected / conditional Zakat** | What would be due if the hawl completes and wealth stays at its current level; always labelled as an estimate. |

---

## 4. Decision Summary Matrix

| ID | Topic | Adopted approach | Default | Alternatives | Scholarly status | Implementation status |
|---|---|---|---|---|---|---|
| 1 | Nisab standard | Gold or silver nisab, with gray-zone notice | Gold, 85 g | Silver, 595 g | Nisab agreed; metal choice for money differs | **Tested** (`Zakat::Nisab`, gray-zone notice) |
| 2 | Hawl | Evaluated from daily balances | Hanafi (both ends of year) | Majority (continuous) | Recognised difference | **Tested** (`Zakat::Hawl`, repeating anniversaries) |
| 3 | Year type | Lunar 2.5%; Gregorian 2.577% | Lunar | Gregorian | Lunar is the basis; solar adjustment is contemporary practice | **Tested** (`Zakat::Rate`) |
| 4 | Newly acquired wealth | Aggregated into one annual Zakat date | Aggregate (Hanafi) | None (documented) | Recognised difference | **Tested** (daily totals, no per-deposit hawl) |
| 5 | Debts | Policy-based deduction | Due within 12 months | No deduction; full balance | Recognised difference; 12-month rule is contemporary | **Tested** (`Zakat::DebtDeduction`) |
| 6 | Jewelry | Savings always zakatable; worn jewelry per setting | Zakatable (Hanafi) | Exempt (majority) | Recognised difference | **Tested** (`Zakat::Classifier`) |
| 7 | Investments & crypto | Classified by intention | Full market value (marked as default) | Long-term: user ratio on securities, cash in full | Contemporary ijtihad | **Tested** (defaults by type; long-term % on securities only) |
| 8 | Retirement | Excluded unless user includes | Excluded | Net withdrawable %; full | Contemporary difference | **Tested** (retirement subtypes default to excluded) |
| 9 | Property, vehicles, other | Usage-based classification | Personal (0) | Rental, trade | Personal-use exemption agreed; trade goods by consensus | **Tested** (defaults by type, usage per account) |
| 10 | Metal prices | Market data (Yahoo Finance) or manual, dated, per currency | Latest price on/before date; earliest price as estimate before it | — | Technical decision | **Tested** (manual + market-data import) |
| 11 | Individual Zakat | Per-user calculation over the user's finance accounts | Owned + opted-in shared | Manual exclusion | Zakat is individual | **Tested** (`finance_accounts`, `writable_by`) |
| 12 | Monthly breakdown | 12 month-end snapshots, same calculator | — | — | Planning aid, not a ruling | **Tested** (`Zakat::MonthlyBreakdown`) |

---

## 5. Detailed Research and Design Decisions

Worked examples use **illustrative** prices and balances in ILS (₪). Unless stated otherwise: gold = ₪300/g, so the gold nisab = 85 × 300 = **₪25,500**.

### Choosing rules from different schools

Each setting (nisab, hawl, year, debts, jewelry) is a separate issue with its own recognised positions, so a user may follow one school for the hawl and another for jewelry. This was checked because mixing schools (*talfiq*) is restricted.

- **Separate issues are not talfiq.** Egyptian Dar al-Iftaa defines talfiq as combining schools *within the parts of one ruling* in a form no school holds, and states that following more than one school in independent issues is not talfiq, since a layperson is not bound to one school in every issue [S38].
- **Within one act of worship** most later jurists forbade talfiq; Dar al-Iftaa adopts the view that permits it under conditions: a real need, not whim or escaping obligations; no conflict with consensus, a definitive text or the aims of the Shariah; and the follower believes the chosen view is stronger [S38].
- **Picking the easiest option everywhere is not allowed.** The International Islamic Fiqh Academy permits taking the easier opinions only within limits and not "solely on the basis of a person's desire"; talfiq is forbidden when it serves mere desire, overturns a judicial ruling, opposes consensus or produces a combination no mujtahid approves [S39].

**In the app.** The settings page states this above the rules, with both sources: choose each rule by conviction or by following a scholar you trust, not because it lowers the amount. The app does not block any combination, because every option is a recognised position and the choice belongs to the user. This is a summary of published sources, not a fatwa.

---

### Decision 1 — Nisab Standard

#### Decision Statement
The app supports the gold nisab (85 g) and the silver nisab (595 g); the user chooses in settings. **Default: gold.** When wealth lies between the two thresholds, the app states that nothing is due under gold and shows what would be due under silver.

#### Islamic Ruling and Scholarly Status
- **Established:** the nisab of money is 20 dinars of gold or 200 dirhams of silver [S01].
- **Contemporary ijtihad:** conversion to grams. 20 × 4.25 g = 85 g is the view of most contemporary scholars and is adopted by the Jordanian Iftaa' Department [S09]; 200 × 2.975 g = 595 g of silver [S10].
- **Recognised difference:** whether paper money is measured by gold or silver. The two thresholds no longer have equal value [S12].

#### Primary Evidence
- Hadith of ʿAli (RA), *Sunan Abi Dawud* 1573 (graded sahih by al-Albani): nothing is due on gold until it reaches twenty dinars; on two hundred dirhams held for a year, five dirhams are due [S01].

#### Comparative Scholarly Opinions
| Position | Holders | Effect |
|---|---|---|
| Gold standard for money | Jordanian Iftaa' Department [S09]; al-Qaradawi [S12] | Higher threshold; fewer people liable |
| Silver standard for money | e.g. Dr. Muhammad al-Taʾwil's fatwa (2001) [S13] | Lower threshold; more people liable |
| Other gram conversions | *al-Fiqh al-Manhaji*: dinar 4.8 g → 96 g [S09]; Alternative conversion 87.48 g / 612.36 g; school attribution not verified [S11] | Not implemented |

#### Adopted Approach and Justification
Gold by default, because it is the position of the local reference institution [S09] and of the contemporary work [S12]. Silver is offered because it is a recognised opinion [S13]. **Correction:** the original image attributed the gold default to AAOIFI SS 35. That could not be verified, and SS 35 addresses financial institutions [S14]. The attribution was therefore removed (see [Section 12](#12-decision-validation-and-correction-log)).

#### User Configuration and Defaults
`zakat_settings.nisab_standard` ∈ {`gold`, `silver`}, default `gold`, enforced by check constraint `chk_zakat_settings_nisab_standard` — **Implemented**.

#### Calculation Methodology
```
GOLD_GRAMS   = 85
SILVER_GRAMS = 595
nisab(date, currency) = grams(standard) × price_per_gram(metal, date, currency)
meets_nisab           = net_zakatable_wealth >= nisab          # equality counts
gray_zone             = silver_nisab <= wealth < gold_nisab     # both prices required
```
Reaching the nisab is **necessary but not sufficient**: Zakat is confirmed only when the hawl condition ([Decision 2](#decision-2--hawl-calculation)) is also satisfied.

#### Worked Examples
| Case | Inputs | Result |
|---|---|---|
| Above nisab | Bank ₪20,000 + cash ₪3,000 + stocks ₪7,000 = ₪30,000; full hawl | 30,000 ≥ 25,500 → Zakat = 30,000 × 2.5% = **₪750** |
| Equal | Wealth = ₪25,500 exactly; full hawl | Due: 25,500 × 2.5% = **₪637.50** |
| Below | Wealth ₪20,000 | Not due |
| Silver nisab | Silver = ₪3.5/g | 595 × 3.5 = **₪2,082.50** |
| Gray zone | Wealth ₪10,000, gold standard, silver ₪3.5/g | Not due under gold; under silver: 10,000 × 2.5% = ₪250 (shown as alternative) |

The owner of these assets holds no gold at all; gold is only the measuring stick.

#### Technical Implementation
`Zakat::Nisab` (`app/models/zakat/nisab.rb`) — **Tested**. It reads prices from `ZakatMetalPrice` ([Decision 10](#decision-10--historical-gold-and-silver-prices)). `ZakatController#show` also computes the nisab under the other metal and shows a notice when wealth sits between the two (gray zone).

#### Edge Cases and Expected Behaviour
| Case | Behaviour |
|---|---|
| No price for the selected metal at all | Status `missing_metal_price`; no Zakat figure; link to add a price |
| Date before the first price entered | The earliest price is used and the figure is labelled an estimate, so entering a price today does not restart the hawl |
| Only one metal priced | Gray-zone check returns false; no alternative shown |
| Price stored in another currency | Converted with Sure's exchange rate for that date; if missing → `exchange_rate_missing` |

#### Validation and Test Scenarios
Gold ₪300 → nisab ₪25,500. Silver ₪3.5 → ₪2,082.50. Wealth = nisab → meets. Gray zone true at ₪10,000 and false at ₪30,000. No price → nil.

#### Assumptions and Known Limitations
Prices refer to pure (24K) gold and pure silver. Purity conversion of the user's own jewelry is not automated.

#### Unsupported Scholarly Opinions or Cases
96 g and 87.48 g / 612.36 g conversions; nisab measured in 21K gold; automatic market price feeds.

#### References
[S01] [S09] [S10] [S11] [S12] [S13] [S14]

---

### Decision 2 — Hawl Calculation

#### Decision Statement
The hawl is evaluated from Sure's stored daily balances. Two methods are supported: **Hanafi (default)** and **majority**. The user may set a hawl start date manually. When records do not cover the required period, the app reports the hawl as **unconfirmed** instead of guessing.

#### Islamic Ruling and Scholarly Status
- **Established:** no Zakat on wealth until a year passes over it [S01][S02]. The year is lunar [S18].
- **Recognised difference** on wealth falling below the nisab during the year [S19][S20]:
  - Majority (Maliki, Shafiʿi, Hanbali): the nisab must exist throughout the year; a drop restarts the hawl.
  - Abu Hanifa: the nisab is required at the start and end of the year; a decrease in between does not matter.

#### Primary Evidence
*Sunan Abi Dawud* 1573 includes the statement that no Zakat is due on wealth until a year passes over it [S01]. *Sunan Ibn Majah* 1792 carries the same wording from ʿAʾisha (RA). The cited edition reports a hasan grading by Darussalam [S02].

#### Comparative Scholarly Opinions
| Method | Start | Breaks when | Source |
|---|---|---|---|
| Hanafi | First day wealth reaches nisab (or user date) | Wealth is entirely lost during the year | [S19][S20]; complete depletion rule also referenced in [S32] |
| Majority | First day of the latest unbroken run above nisab | Wealth falls below nisab on any day | [S19] |

#### Adopted Approach and Justification
Hanafi is the default for consistency with Decision 4 (aggregating newly acquired wealth is a Hanafi position). Majority is available as a setting. This is a **product default**, not a claim that one view is stronger.

#### User Configuration and Defaults
`hawl_method` ∈ {`hanafi`, `majority`}, default `hanafi`; `hawl_start_date` (nullable) — **Implemented** (columns and constraints).

#### Calculation Methodology
```
series  = daily net zakatable wealth over [as_of − hawl_days − 30, as_of]   # one query
nisab_d = nisab on each day (historical price, Decision 10)

Hanafi:   start = validated user date OR first day wealth ≥ nisab after the last confirmed complete depletion of relevant owned wealth
          complete if wealth(start) ≥ nisab_start AND wealth(as_of) ≥ nisab_as_of
          AND as_of − start ≥ hawl_days
          AND no confirmed complete depletion of relevant owned wealth in between
          # zero net wealth after debt deductions is not proof of depletion
Majority: start = first day of the latest run where wealth ≥ nisab every day
          complete if as_of − start ≥ hawl_days
If start would precede the first stored balance → history_insufficient
```
Statuses: `complete`, `in_progress` (with days remaining and completion date), `broken` (with date), `insufficient_history`, `below_nisab`.

**Repeating years (implemented).** Zakat falls due on each anniversary of the hawl start: `due_on = start + n × hawl_days`, the latest one on or before today. The amount is computed from the net wealth held **on that anniversary**, not today. Once the user marks that year as paid (`zakat_payments`), the page moves on to `next_due_on`. Daily balances are read back to the first stored balance (capped at 10 years) so the anniversary does not drift. Total loss under the Hanafi rule is tested on **zakatable assets before debts**, as required by safeguard D2.

#### Worked Examples
**Ahmad** (nisab ₪25,500): Ramadan 1447 ₪30,000 → Dhu al-Hijja ₪15,000 → Ramadan 1448 ₪40,000.

| Method | Result |
|---|---|
| Hanafi | Above nisab at both ends and never zero → complete → 40,000 × 2.5% = **₪1,000** |
| Majority | Fell below nisab in Dhu al-Hijja → broken; a new hawl starts when wealth regained the nisab → **₪0 now** |
| Hanafi, wealth hit ₪0 mid-year | Broken |

#### Technical Implementation
`Zakat::Calculator#wealth_by_date` (daily series) and `Zakat::Hawl` — **Tested**. They rely on the `balances` table, one row per account per date per currency, unique on `(account_id, date, currency)` — **Existing**.

#### Edge Cases and Expected Behaviour
| Case | Behaviour |
|---|---|
| No balance row before the needed start | `insufficient_history`; expected Zakat shown separately as an estimate. A start date set by the user before the first record is trusted as the anniversary |
| Gaps between balance rows | Last known balance carried forward (Sure materialises daily balances; a gap is not treated as zero) |
| Retroactive transaction | Sure re-materialises balances from the changed date; the hawl is recomputed on next view |
| Nisab price changes during year | Each day compared with that day's nisab |

#### Validation and Test Scenarios
Ahmad example under both methods; zero mid-year; six months of records → `insufficient_history`; manual start date honoured; several years of history → due on the latest anniversary; paid year → next anniversary.

#### Assumptions and Known Limitations
- The **current** debt deduction is applied to every day of the series (historical debt schedules are not reconstructed).
- The 354-day hawl is a fixed approximation; see Decision 3.

#### Unsupported Scholarly Opinions or Cases
A separate hawl per individual deposit ([Decision 4](#decision-4--newly-acquired-wealth)).

#### References
[S01] [S02] [S18] [S19] [S20]

---

### Decision 3 — Lunar vs. Gregorian Year

#### Decision Statement
Default: lunar year, 354 days, 2.5%. Option: Gregorian year, 365 days, 2.577%. Hijri dates are displayed beside Gregorian dates.

#### Islamic Ruling and Scholarly Status
- **Established:** the Zakat year is lunar [S18]; the rate on money is one-fortieth (2.5%) [S01].
- **Contemporary practice:** when a solar year is used, the rate is raised to 2.577% to compensate for the extra days. This is reported from AAOIFI SS 35 [S15], applied by NZF, which nevertheless advises the lunar calendar [S16], and explained arithmetically as adding 11/354 to the rate [S16].

#### Primary Evidence
[S01] (rate: five dirhams per two hundred); [S18] (lunar months as the basis for rulings).

#### Comparative Scholarly Opinions
Lunar is the default basis. The solar adjustment is accepted by the bodies above as a practical alternative. No source consulted treats 2.5% on a solar year as equivalent.

#### Adopted Approach and Justification
Lunar default; Gregorian offered for users whose financial records follow a calendar year. The supplied review identifies clause 3/2/4 in the secondary transcription [S15], including 2.5775% for leap years. Official text and leap-year implementation remain pending; the fixed-rate MVP is an approximation.

#### User Configuration and Defaults
`year_type` ∈ {`lunar`, `solar`}, default `lunar` — **Implemented**.

#### Calculation Methodology
```
lunar: rate = 0.025,   hawl_days = 354
solar: rate = 0.02577, hawl_days = 365
check: 0.025 × 365 / 354 = 0.025776…  → published constant 0.02577 [S15][S16]
```
The published constant is used as-is rather than recomputed, so results match the cited sources.

#### Worked Examples
| Year | Rate | Zakat on ₪40,000 |
|---|---|---|
| Lunar | 2.5% | **₪1,000.00** |
| Gregorian | 2.577% | 40,000 × 0.02577 = **₪1,030.80** |

Drift: applying 2.5% on a 365-day cycle delays each payment by about 11 days; after roughly 33 years (≈ 354/11 ≈ 32.2) one full lunar year's Zakat would be missed.

#### Technical Implementation
`Zakat::Rate` — **Tested** (`LUNAR_PERCENT = 0.025`, `SOLAR_PERCENT = 0.02577`). Hijri display via the browser's `Intl.DateTimeFormat` with the `islamic-umalqura` calendar in `hijri_date_controller.js` — **Implemented** (display only). Ruby's standard library has no Hijri calendar; the calculation counts days and does not rely on it.

#### Edge Cases and Expected Behaviour
Actual Hijri years are 354 or 355 days, and Gregorian years 365 or 366. The app uses fixed day counts (354 / 365) and labels them as such.

#### Validation and Test Scenarios
Rate and hawl_days per setting; ₪40,000 → ₪1,000 / ₪1,030.80; Hijri date renders next to Gregorian (manual browser check).

#### Assumptions and Known Limitations
Fixed-day approximation; Hijri display depends on browser support for the `islamic-umalqura` calendar.

#### Unsupported Scholarly Opinions or Cases
Calendar-exact Hijri anniversaries computed on the server.

#### References
[S01] [S15] [S16] [S16] [S18]

---

### Decision 4 — Newly Acquired Wealth

#### Decision Statement
The app uses one annual Zakat date per user and applies Zakat to all zakatable wealth held on that date, including wealth received during the year. This is the Hanafi aggregation approach. A separate hawl for each new inflow is **not supported** and is documented as a limitation.

#### Islamic Ruling and Scholarly Status
**Recognised difference** [S20]:
- **Hanafi:** profit and wealth acquired by other means (e.g. inheritance, gift) are added to an existing nisab and paid together when its hawl completes.
- **Maliki:** trade profit follows its capital; wealth acquired by other means (inheritance, gift) starts a new hawl from the day it is acquired.
- **Shafiʿi and Hanbali:** the independent-hawl approach is reported in the comparative research; exact school-specific exceptions are outside the implemented scope.

#### Primary Evidence
The general hawl evidence [S01][S02]. Ibn Majah places 1792 in the chapter "one who acquires wealth" [S02]. A separate narration specific to acquired wealth (from Umm Saʿd) is graded weak by al-Albani and is not relied upon.

#### Comparative Scholarly Opinions
See above. The practical difference is whether a salary received one month before the Zakat date is included this year or next year.

#### Adopted Approach and Justification
Sure stores balances, not the provenance of each unit of money. With hundreds of transactions a year, identifying which money was spent first would require arbitrary assumptions. Aggregation gives a deterministic, explainable result, and the competing view is disclosed.

**Under the majority setting this is paying early.** The original majority rule gives each new amount its own year, but paying Zakat on all savings at the first anniversary, counting it as early payment (*taʿjīl*) for amounts whose year has not completed, is permitted; Ibn Baz calls it better [S40]. The settings page says so under the majority option.

**Cross-decision note:** if the user selects the **majority** hawl method (Decision 2) while aggregation remains in force, the resulting configuration is a **hybrid**: majority continuity rule plus Hanafi aggregation. It is **not** a full implementation of the majority opinion, and the explanation screen states this.

#### User Configuration and Defaults
No setting; aggregation is always applied. An explanation line with key `combined_wealth_acquired` is shown.

#### Calculation Methodology
Zakat base = net zakatable wealth at the Zakat date (Decision 2 determines whether the hawl is complete).

#### Worked Examples
**Sara:** ₪30,000 held a full year + ₪5,000 salary one month before the Zakat date.

| Approach | Result |
|---|---|
| Aggregation (adopted) | 35,000 × 2.5% = **₪875** |
| Independent hawl (not supported) | 30,000 × 2.5% = ₪750 now; the ₪5,000 is due after its own year, if still held |

#### Technical Implementation
No new class; handled by `Zakat::Calculator` reading the balance at `as_of` — **Tested** (`recalculation_test.rb`).

#### Edge Cases and Expected Behaviour
Inflow on the Zakat date itself is included. Large late-year inflows are flagged in the explanation.

#### Validation and Test Scenarios
Sara example → ₪875; explanation line present under both hawl methods.

#### Assumptions and Known Limitations
Always aggregates; hybrid configuration under the majority setting.

#### Unsupported Scholarly Opinions or Cases
Per-inflow hawl tracking.

#### References
[S01] [S02] [S20] [S40]

---

### Decision 5 — Deductible Liabilities and Debts

#### Decision Statement
Default: deduct obligations **due within the next 12 months**: the full credit-card balance, and for each loan 12 × the monthly instalment, capped at the outstanding balance. Where data is insufficient, the app asks the user. Alternatives: **no deduction** or **full outstanding balance**.

#### Islamic Ruling and Scholarly Status
**Recognised difference** [S21]:
- **Shafiʿi:** debt does not prevent Zakat.
- **Hanafi:** a debt owed to people prevents Zakat to the extent of the debt.
- **Hanbali:** debt that consumes or reduces the nisab prevents Zakat, in cash and in crops and livestock alike.
- **Maliki:** debt prevents Zakat on gold, silver and cash unless other assets can cover it; it does not affect crops, livestock or minerals.
- The *full balance* option follows the Hanafi and Hanbali views; *no deduction* follows the Shafiʿi view. Dar al-Iftaa's own fatwa adopts the Hanafi view [S21].
- **Contemporary approach:** AAOIFI's net-assets method, written for **institutions**, deducts liabilities payable during the financial year [S15]. Applying it to individuals is **contemporary ijtihad by analogy**, not a classical position.

#### Primary Evidence
ʿUthman ibn ʿAffan (RA) used to announce that the month of Zakat had come, and that whoever owed a debt should settle it so that Zakat could be paid on what remained. Reported in *al-Muwatta'*, Book of Zakat [S05]. **Note:** the report supports deducting debts generally; it does **not** itself define a 12-month window.

#### Comparative Scholarly Opinions
| Policy | Basis | Khaled example |
|---|---|---|
| No deduction | Shafiʿi [S21] | 50,000 × 2.5% = **₪1,250** |
| Full balance | Hanafi and Hanbali [S21] | 50,000 − 303,000 < 0 → **₪0** |
| Due within 12 months (default) | Contemporary analogy to [S15] | 50,000 − 3,000 − 24,000 = 23,000 < 25,500 → **₪0** |

#### Adopted Approach and Justification
The 12-month policy avoids two extremes: ignoring obligations the user must actually pay this year, and letting a 25-year mortgage remove all liability. It is presented as a **product default grounded in a contemporary method**, not as the only valid view. The original image's phrase "the fairest" was removed.

#### User Configuration and Defaults
`debt_method` ∈ {`due_within_year`, `no_deduction`, `full_balance`}, default `due_within_year` — **Implemented**. Per account: `zakat_account_settings.annual_due_amount` (≥ 0) — **Implemented**.

#### Calculation Methodology
```
CreditCard      → full balance
Loan            → annual_due_amount if set,
                  else min(12 × loan.monthly_payment, outstanding balance)
                  if monthly_payment is nil → deduction 0, needs_input = true
OtherLiability  → annual_due_amount if set, else 0 with needs_input = true
net = max(0, assets − deductions)
```
`Loan#monthly_payment` is **Existing**. It returns `nil` unless the loan has a term, an interest rate and a **fixed** rate type. Variable-rate loans therefore require user input.

#### Worked Examples
Khaled: bank ₪50,000; credit card ₪3,000; mortgage outstanding ₪300,000 at ₪2,000/month.
- Default: 50,000 − 3,000 − 24,000 = 23,000 → below nisab → **₪0**.
- Same with ₪100,000 in the bank: 100,000 − 27,000 = 73,000 → 73,000 × 2.5% = **₪1,825**.
- Loan instalment ₪2,000, outstanding ₪10,000 → deduction capped at **₪10,000**.

#### Technical Implementation
`Zakat::DebtDeduction` — **Tested**. Loan payments include interest, so 12 × the monthly payment can slightly exceed the principal due; this is stated on the page. Each debt appears as its own explanation line (e.g. "Mortgage: ₪24,000 deducted (12 × ₪2,000)").

#### Edge Cases and Expected Behaviour
| Case | Behaviour |
|---|---|
| Variable-rate loan | needs_input; deduction 0 until provided |
| Overdue instalments | Not modelled separately; user adjusts `annual_due_amount` |
| Interest vs principal | Instalment deducted as recorded; split not modelled |
| Same debt counted twice | Each liability account deducted once; liabilities are never also counted as assets |

#### Validation and Test Scenarios
Card ₪3,000 → 3,000; loan 2,000/300,000 → 24,000; loan 2,000/10,000 → 10,000; missing data → 0 + needs_input; `no_deduction` → 0; `full_balance` → full.

#### Assumptions and Known Limitations
Card balances are assumed payable within the month. Historical debt levels are not used for past hawl days (Decision 2).

#### Unsupported Scholarly Opinions or Cases
Debts owed **to** the user (receivables); distinguishing debts to people from debts to God (vows, expiations) [S21].

#### References
[S05] [S15] [S21]

---

### Decision 6 — Personal Gold and Silver Jewelry

#### Decision Statement
Gold and silver held for savings or investment are always zakatable. Worn personal jewelry is zakatable by default (Hanafi); the user can exempt it (majority).

#### Islamic Ruling and Scholarly Status
- **Agreed:** gold and silver held as money or bullion are zakatable [S22].
- **Recognised difference** on permissible jewelry worn for adornment [S22]: zakatable per the Hanafis, one view of al-Shafiʿi and one narration from Ahmad; exempt per the majority (Maliki, Shafiʿi, Hanbali).
- **Agreed:** jewelry of gems (pearls, rubies, etc.) is not zakatable unless held for trade [S22]. Prohibited jewelry (e.g. gold worn by men) is zakatable [S22].

#### Primary Evidence
- Woman with two heavy gold bangles on her daughter's wrists, asked whether she paid their Zakat: *Sunan Abi Dawud* 1563, graded hasan by al-Albani [S03]. Al-Tirmidhi, reporting related chains, commented that nothing is authentic from the Prophet ﷺ in this chapter [S31] (reference identified in the research review).
- ʿAʾisha (RA) did not pay Zakat on the jewelry of her orphaned nieces, and Ibn ʿUmar (RA) did not pay Zakat on the gold jewelry of his daughters and slave-girls: *al-Muwatta'*, Book of Zakat [S04].

#### Comparative Scholarly Opinions
See ruling. Each side relies on the evidence above.

#### Adopted Approach and Justification
Zakatable by default as the more cautious option; exemption is one setting away and the explanation names the opinion applied.

#### User Configuration and Defaults
`jewelry_zakatable` (boolean, default `true`) — **Implemented**. Per asset: `usage` ∈ {`gold_savings`, `silver_savings`, `gold_jewelry`, `silver_jewelry`, …} — **Tested**.

#### Calculation Methodology
```
gold_savings / silver_savings  → ratio 1
gold_jewelry / silver_jewelry  → ratio 1 if jewelry_zakatable else 0
```
The result then goes through the same nisab and hawl checks as all other wealth.

#### Worked Examples
**Reem:** savings gold ₪20,000; worn jewelry ₪40,000; no other wealth; nisab ₪25,500; full hawl.

| Setting | Zakatable | Result |
|---|---|---|
| Zakatable (default) | 60,000 ≥ 25,500 | 60,000 × 2.5% = **₪1,500** |
| Exempt (majority) | 20,000 < 25,500 | **₪0** (below nisab) |

**Correction:** the original image showed **₪500** for the majority case (20,000 × 2.5%). That skips the nisab check. Under the majority view Reem owes nothing unless she has other zakatable wealth that brings the total to the nisab.

#### Technical Implementation
Handled inside `Zakat::Classifier` for `OtherAsset` accounts — **Tested**. Gold is entered as an `OtherAsset` account valued in currency.

#### Edge Cases and Expected Behaviour
Purity and net metal weight are the user's responsibility when entering the value; gemstones are excluded by entering only the metal value.

#### Validation and Test Scenarios
Jewelry default → 1; with `jewelry_zakatable: false` → 0; savings gold unaffected by the setting; Reem example under both settings.

#### Assumptions and Known Limitations
The value is entered by the user; no weight-or-karat calculator.

#### Unsupported Scholarly Opinions or Cases
"Zakat of jewelry is lending it" and "pay once in a lifetime" positions; excessive-quantity thresholds.

#### References
[S03] [S04] [S22]

---

### Decision 7 — Stocks, Investments, and Cryptocurrencies

#### Decision Statement
Investment accounts are zakatable on their **full market value** by default (trading intention). If the user marks an account as **long-term**, they enter the zakatable-asset percentage and only that share is included. Cryptocurrency is included at full market value as a documented assumption.

#### Islamic Ruling and Scholarly Status
- **Contemporary institutional rulings.** The IIFA (Resolution 28 (3/4), 1988) addressed Zakat on company shares [S23]. Resolution 121 (3/13), 2001, deals with shares held for income: the shareholder pays on the zakatable portion of the company's assets corresponding to his shares, investigating as far as possible. If the company holds no zakatable assets, Zakat is on the income only [S24]. The Jordanian Iftaa' Department distinguishes shares bought for trading from long-term holdings [S29].
- **Crypto: contemporary disagreement.** It is treated as zakatable by NZF (currency ruling) [S28] and by the Perlis State Fatwa Committee (as trade goods) [S27]. Some bodies dispute the permissibility of Bitcoin itself, e.g. the Indonesian Ulema Council [S30].

#### Primary Evidence
None specific to modern shares or crypto; rulings rest on analogy to trade goods and money [S08].

#### Comparative Scholarly Opinions
| Holding | Treatment | Source |
|---|---|---|
| Shares for trading | Full market value | [S29] |
| Shares for income / long-term | Zakatable-asset share of the company; income only if none | [S24][S29] |
| Crypto | Full current market value is the adopted product assumption; cited Bitcoin rulings differ in classification and valuation | [S27][S28] |

#### Adopted Approach and Justification
Users may not have access to company balance sheets, so full value is the conservative default. The ratio option exists for users who know it. The ratio method is an **estimation method**, not an established religious figure.

#### User Configuration and Defaults
`usage` (`trading` default / `long_term`) and `zakatable_percent` (0–100, check-constrained) — **Implemented** (columns).

#### Calculation Methodology
```
Investment, trading (default)  → ratio 1
Investment, long_term          → ratio = zakatable_percent / 100 ; nil → needs_review
Crypto                         → ratio 1 (documented assumption)
Retirement subtypes            → Decision 8 (checked first)
```
**Denominator:** the percentage is applied to the account's market value on the Zakat date, i.e. the Sure account balance.

#### Worked Examples
Stocks worth ₪100,000, full hawl, above nisab:

| Intention | Result |
|---|---|
| Trading (default) | 100,000 × 2.5% = **₪2,500** |
| Long-term, 30% zakatable assets | 30,000 × 2.5% = **₪750** |

#### Technical Implementation
`Zakat::Classifier` — **Tested**. Unclassified brokerage accounts default to market value and crypto to market value, both marked *default* in the UI. Long-term shares apply the user's percentage to the invested part only (`end_cash_balance` counts in full, safeguard D7). Sure's `Investment` model exposes subtype-based `tax_treatment` — **Existing**.

#### Edge Cases and Expected Behaviour
| Case | Behaviour |
|---|---|
| Long-term with no percentage | Excluded from total; warning `needs_review` |
| Cash inside a long-term investment account | The percentage is applied to the whole balance, cash included → **limitation**: cash should be fully zakatable |
| Holdings also tracked as separate accounts | Each Sure account is counted once; users must not duplicate holdings |

#### Validation and Test Scenarios
Default investment → 1; long-term 30 → 0.3; long-term nil → needs_review; crypto → 1.

#### Assumptions and Known Limitations
Crypto treated as money-like; restricted, staked or inaccessible tokens are not detected.

#### Unsupported Scholarly Opinions or Cases
Income-only Zakat for companies with no zakatable assets; automatic retrieval of company zakatable ratios.

#### References
[S08] [S23] [S24] [S27] [S28] [S29] [S30]

---

### Decision 8 — Retirement and Pension Accounts

#### Decision Statement
Retirement accounts are **excluded by default**, because their ownership is incomplete while access is restricted. The user can include any retirement account and specify the share they could withdraw after penalties and taxes.

#### Islamic Ruling and Scholarly Status
- **Agreed principle:** complete ownership is a condition of Zakat.
- **Contemporary difference:**
  - AMJA: Zakat is due annually on the withdrawable amount minus the prescribed penalty and tax [S25].
  - Zakat Foundation of America: Zakat is owed if one has full, free access, and its page also presents the net-withdrawable view [S26].

#### Primary Evidence
None specific; based on the complete-ownership condition.

#### Comparative Scholarly Opinions
| Option | Basis | ₪80,000 fund, 30% penalty+tax |
|---|---|---|
| A — Exclude while restricted (default) | Incomplete ownership; [S26] | **₪0** now |
| B — Net withdrawable | AMJA [S25] | 80,000 × 70% = 56,000 × 2.5% = **₪1,400** |
| C — Full value | Precautionary | 80,000 × 2.5% = **₪2,000** |

#### Adopted Approach and Justification
Excluded by default because withdrawal restrictions cannot be inferred from Sure data. User confirmation is required to include.

#### User Configuration and Defaults
Per account: `usage = included_retirement` with `zakatable_percent` (70 for option B, 100 for option C) — **Tested** (`retirement_included` + `zakatable_percent`).

#### Calculation Methodology
```
retirement subtype, no usage → ratio 0, rule "incomplete ownership"
included_retirement + percent → ratio = percent / 100
included_retirement, no percent → needs_review
```

#### Worked Examples
See the table above.

#### Technical Implementation
**Correction:** the plan relied on `account.tax_advantaged?` (**Existing**, via `TaxTreatable`) to detect retirement accounts. That method returns true for every tax-deferred, tax-exempt or tax-advantaged subtype. This includes accounts such as ISA, TFSA, HSA and 529 plans, which are not necessarily locked. **Tax classification does not imply inaccessibility.** Adopted: detect retirement by an explicit list of retirement subtypes (e.g. `401k`, `roth_401k`, `403b`, `457b`, `ira`, `roth_ira`, `sep_ira`, `simple_ira`, `pension`, `retirement`, `rrsp`, `sipp`, `super`) and let the user reclassify any account. **Implemented:** `Zakat::Classifier::RETIREMENT_SUBTYPES` plus tax-deferred treatment default to *excluded*, marked as a default for the user to check.

#### Edge Cases and Expected Behaviour
Unvested employer contributions, loans against the plan, and vested-only balances are not separable in Sure; the user's percentage must account for them.

#### Validation and Test Scenarios
401k subtype → 0; included at 70 → 0.7; brokerage unaffected → 1.

#### Assumptions and Known Limitations
Penalty and tax rates are user-estimated.

#### Unsupported Scholarly Opinions or Cases
Paying accumulated Zakat for prior years upon withdrawal.

#### References
[S25] [S26]

---

### Decision 9 — Real Estate, Vehicles, and Other Assets

#### Decision Statement
Property and vehicles for personal use or rental are not zakatable; rent becomes zakatable once it sits in cash. Property and vehicles held **for trade** are zakatable at market value. Unclassified "other assets" are flagged **needs classification** instead of being guessed.

#### Islamic Ruling and Scholarly Status
- **Agreed:** no Zakat on personal-use items: a Muslim owes no Zakat on his horse or slave (al-Bukhari 1464; Muslim 982) [S06]. Homes and cars are treated by analogy.
- **Consensus:** trade goods are zakatable once a hawl passes, as reported by Ibn al-Mundhir [S08].
- **Correction:** the Samura ibn Jundub hadith cited in the image, *Sunan Abi Dawud* 1562, is graded **weak** by al-Albani [S07]. It is not used as primary evidence.

#### Primary Evidence
[S06] for personal use; consensus [S08] for trade goods.

#### Comparative Scholarly Opinions
Rental property: the contemporary view treats the property as non-zakatable and its rental income as money [S23] (the IIFA references its Resolution 2 (2/2) on rented real estate).

#### Adopted Approach and Justification
Usage is a user statement of intention, because intention cannot be inferred from data. For this product, trade classification requires acquisition with resale intent, following the cited Shafi’i approach [S33]; disputed cases are referred for review. A later decision to sell a personal asset does not automatically trigger trade classification. The UI asks for usage explicitly.

#### User Configuration and Defaults
`usage` ∈ {`personal`, `rental`, `trade`} for Property and Vehicle (default `personal`); OtherAsset has no default and requires classification.

#### Calculation Methodology
```
Depository              → 1 (cash)
Property / Vehicle      → personal 0 · rental 0 · trade 1
OtherAsset (no usage)   → 0 + needs_review
Loan / CreditCard / OtherLiability → 0 (handled by Decision 5)
```

#### Worked Examples
Asset worth ₪500,000:

| Asset | Treatment | Zakat |
|---|---|---|
| Family home | Exempt | ₪0 |
| Personal car | Exempt | ₪0 |
| Rented apartment | Value exempt; rent already in bank balance | ₪0 on the property |
| Property / car held for trade | Market value | **₪12,500** |
| Land bought for resale | As trade | **₪12,500** |

#### Technical Implementation
`Zakat::Classifier#treatment_for(account)` returning `Zakat::Treatment(ratio, rule_key, source_keys, needs_review, default_applied, securities_only)` — **Tested**. Account types come from `Accountable::TYPES` = Depository, Investment, Crypto, Property, Vehicle, OtherAsset, CreditCard, Loan, OtherLiability — **Existing**.

#### Edge Cases and Expected Behaviour
Rental income is counted once, through the bank balance where it was received; the property is never also counted. Two unclassified assets produce a single warning: "2 assets need classification".

#### Validation and Test Scenarios
Property default → 0 (rule "residence"); trade → 1; vehicle default → 0; OtherAsset without usage → needs_review; depository → 1.

#### Assumptions and Known Limitations
Market value is whatever the user records in Sure.

#### Unsupported Scholarly Opinions or Cases
Business inventory accounting; Maliki distinction between active and passive traders [S08].

#### References
[S06] [S07] [S08] [S23]

---

### Decision 10 — Historical Gold and Silver Prices

#### Decision Statement
Users enter gold and silver prices per gram with a date and currency. For each date the app uses the most recent price on or before that date, never a future price. It shows the price date and age, and converts currency with Sure's exchange rate for the same date. If no price exists, the nisab is not computed and the user is asked to add one.

#### Islamic Ruling and Scholarly Status
Technical decision. The nisab must be valued at the relevant time, so a date-aware price is required.

#### Primary Evidence
Not applicable.

#### Comparative Scholarly Opinions
Not applicable.

#### Adopted Approach and Justification
An external price API was rejected: it needs a key, can fail during the demo, adds a dependency, and historical prices are harder to obtain. Manual entry works offline and supports historical months.

#### User Configuration and Defaults
Table `zakat_metal_prices` (`family_id`, `metal` ∈ {gold, silver}, `date`, `price_per_gram` > 0, `currency`), unique per family/metal/date/currency — **Implemented**.

#### Calculation Methodology
```
price = latest row where metal = m AND date <= d (same family)
if price.currency != target → Money#exchange_to(target, date: d)
     on Money::ConversionError → nil (status exchange_rate_missing), never 1:1
age_days = d − price.date ; if age_days > 0 → label "estimate, price from <date>"
```
`Money#exchange_to(currency, date:)` and `Money::ConversionError` — **Existing**.

#### Worked Examples
Prices: 1 Jan = ₪300, 1 Mar = ₪320. On 15 Feb → ₪300 (45 days old, shown). On 10 Mar → ₪320. Before 1 Jan → ₪300 used as an estimate (earliest price), labelled on the page.

#### Technical Implementation
`ZakatMetalPrice.latest_for`, `#age_in_days`; `Zakat::MetalPricesController` (create, destroy, import) scoped to `Current.family` — **Tested**.

**Market data (implemented).** `Zakat::MetalPriceImporter` fetches about 400 days of daily prices with Sure's existing, key-less Yahoo Finance provider: COMEX gold `GC=F` and silver `SI=F` front-month futures in USD per troy ounce, divided by 31.1034768 g and converted to the family currency with that day's USD rate (or the latest earlier rate on weekends). Each row is stored with `source = market`; prices the user typed (`source = manual`) are never overwritten. A provider failure leaves existing prices untouched and tells the user to enter one by hand. Futures track the spot price closely but are not identical; this is listed as a limit.

#### Edge Cases and Expected Behaviour
| Case | Behaviour |
|---|---|
| Zero or negative price | Rejected (DB check constraint + validation) |
| Future-dated price | Rejected |
| Other family's price | Not visible; deletion returns 404 |
| Demo prices | Labelled "sample data", not market prices |

#### Validation and Test Scenarios
The three date lookups above; zero price rejected; missing exchange rate → nil; cross-family delete → 404.

#### Assumptions and Known Limitations
Accuracy depends on prices the user enters.

**Correction (adopted design requirement):** the original plan warned only when a price was older than 45 days. That threshold has no religious basis. Implemented: **always** show the price date next to the nisab, and label the result as an estimate whenever the price date differs from the calculation date.

#### Unsupported Scholarly Opinions or Cases
Automatic market prices.

#### References
None (technical decision).

---

### Decision 11 — Individual vs. Household Zakat and Authorization

#### Decision Statement
Zakat is calculated **per user**, over the accounts Sure already counts in that user's finances, using Sure's existing permission system. Each user has their own Zakat settings. Classifying an account requires write permission on it.

#### Islamic Ruling and Scholarly Status
Zakat is an individual obligation on the owner of the wealth. Sure is household-based (`Family`) with shared accounts, so the technical boundary must map to individual ownership.

#### Primary Evidence
Not applicable (principle).

#### Comparative Scholarly Opinions
Not applicable.

#### Adopted Approach and Justification
Verified repository behaviour (**Existing**):
- `User#finance_accounts` returns `family.accounts.included_in_finances_for(self)`.
- `included_in_finances_for(user)` returns accounts the user **owns** plus accounts **shared** with the user where `account_shares.include_in_finances = true`.
- `writable_by(user)` returns accounts the user owns or holds a `full_control` share on.
- `account_shares.permission` ∈ {`full_control`, `read_write`, `read_only`}; `include_in_finances` defaults to `true`.

#### User Configuration and Defaults
`zakat_settings` is one row per user (unique `user_id`) — **Implemented**. `excluded_account_ids` lets the user exclude accounts manually — **Implemented** (column).

#### Calculation Methodology
```
accounts = Current.user.finance_accounts.visible − excluded_account_ids
classification update: Current.family.accounts.writable_by(Current.user).find(id)  → else 404
settings: ZakatSetting.for(Current.user) only
```

#### Worked Examples
| Relationship | Included? |
|---|---|
| Owner | Yes |
| Shared, include in finances = true | Yes |
| Shared, include in finances = false | No |
| Not owned, not shared | No (not accessible) |

**Correction:** the original image equated a view-only share with exclusion. In Sure, inclusion depends on `include_in_finances`, not on `permission`. A `read_only` share with `include_in_finances = true` **is** included in the calculation; the user just cannot change its classification.

#### Technical Implementation
`ZakatController`, `Zakat::SettingsController`, `Zakat::AccountSettingsController`, `Zakat::MetalPricesController`, `Zakat::PaymentsController` — **Tested**; all queries start from `Current.user` / `Current.family`.

#### Edge Cases and Expected Behaviour
**Joint ownership (open issue):** Sure stores no ownership percentage. A jointly owned account included in two users' finances would be counted **in full for both**. Options: (a) add a per-user ownership share — a schema change; (b) document the limitation and rely on manual exclusion. **Adopted design requirement**; (b) is the minimum for submission.

#### Validation and Test Scenarios
A family member cannot see another member's unshared account in their result; shared with `include_in_finances: false` → excluded; `read_only` share → classification update returns 404; other family's account → 404; manually excluded → listed as "excluded".

#### Assumptions and Known Limitations
Access is not proof of ownership; the user confirms which accounts are theirs.

#### Unsupported Scholarly Opinions or Cases
Household-level combined Zakat; ownership shares.

#### References
None (technical decision; repository inspection).

---

### Decision 12 — Monthly Zakat Breakdown and Planning

#### Decision Statement
A table of the last 12 month-ends shows, for each month: calculation date, net zakatable wealth, the nisab at that month's price, nisab status, hawl status, the Zakat that would be due if the hawl ended that day, and data-completeness warnings. A chart and a suggested monthly saving amount are added, all labelled as **estimates**.

#### Islamic Ruling and Scholarly Status
Zakat is annual. Monthly figures are **planning snapshots**, not monthly obligations.

#### Primary Evidence
Not applicable.

#### Comparative Scholarly Opinions
Not applicable.

#### Adopted Approach and Justification
Reuses the exact calculator (same classifier, deductions, nisab, hawl), evaluated at each month-end, so there is one methodology.

#### User Configuration and Defaults
None.

#### Calculation Methodology
```
for each of 12 month-ends m:
  row(m) = Calculator(as_of: m, with_hawl: false)   # balances, debts, FX and price of that day
monthly_set_aside = expected_zakat / months_remaining_in_hawl if months_remaining_in_hawl > 0
otherwise show amount due or unavailable; never divide by zero
```
**Never** sum the 12 rows: each row is an annualised snapshot.

#### Worked Examples
| Month | Net wealth | Nisab | ≥ Nisab | Hawl | Zakat if hawl ended |
|---|---|---|---|---|---|
| 1 | ₪30,000 | ₪25,500 | ✓ | Started | ₪750 |
| 2 | ₪34,000 | ₪26,000 | ✓ | Day 30 | ₪850 |
| 3 | ₪22,000 | ₪26,200 | ✗ | Running (Hanafi) / Broken (majority) | ₪0 |
| 12 | ₪48,000 | ₪27,000 | ✓ | Complete | ₪1,200 |

Expected Zakat ₪1,200 with 12 months remaining → set aside about **₪100/month** (estimate).

#### Technical Implementation
`Zakat::MonthlyBreakdown` — **Tested**. The month holding a hawl anniversary is highlighted, and the page suggests a monthly amount to set aside until the next Zakat date.

#### Edge Cases and Expected Behaviour
A month without a gold price shows "no price" and no nisab. Editing a transaction in month 4 changes month 4 and later rows only.

#### Validation and Test Scenarios
12 rows; missing price row flagged; retroactive change affects month 4 onward only.

#### Assumptions and Known Limitations
Uses the current debt deduction for all months (as Decision 2).

#### Unsupported Scholarly Opinions or Cases
Not applicable.

#### References
None (technical decision).

---

## 6. Unified Zakat Calculation Model

### 6.1 Pipeline

1. **Eligible accounts:** `Current.user.finance_accounts.visible` minus `excluded_account_ids` (Decision 11).
2. **Ownership share:** 100% of each included account. Joint ownership is not modelled (limitation).
3. **Classify** each account → `ratio`, `rule_key`, `needs_review` (Decisions 6–9).
4. **Balances** at `as_of`: latest `balances` row with `date <= as_of`, all accounts in one query.
5. **Valuation:** balance × ratio.
6. **Currency:** convert to `family.primary_currency_code` at `as_of`; failure → warning line, excluded from total.
7. **Liabilities** per `debt_method` (Decision 5).
8. **Net** = max(0, Σ assets − Σ deductions).
9. **Nisab** at `as_of` (Decisions 1, 10).
10. **Nisab check:** net ≥ nisab.
11. **Hawl** status (Decisions 2, 4).
12. **Rate** (Decision 3).
13. **Result** with lines, deductions, warnings and status.

### 6.2 Formulas

```
A        = Σ_i  convert( balance_i(as_of) × ratio_i )
D        = Σ_j  deduction_j(debt_method)
W        = max(0, A − D)
N        = grams(standard) × price(metal, ≤ as_of)
due      = (W ≥ N) ∧ hawl_complete ∧ no blocking warning
zakat    = blocking_warning ? unavailable : (due ? W × rate : 0)
expected = (W ≥ N) ∧ hawl_in_progress ? W × rate : 0        # labelled estimate
```

### 6.3 Status values

| Status (`Zakat::Result#status`) | Meaning | What the page shows |
|---|---|---|
| `due` | A hawl anniversary has passed, wealth met the nisab on it, and it is not marked paid | Amount due = net wealth **on the anniversary** × rate, with a *Mark as paid* form |
| `paid` | The latest anniversary is recorded in `zakat_payments` | Amount paid, next Zakat date and the projection for it |
| `in_progress` | Above nisab, hawl running | Expected Zakat (estimate), start and end dates, days left |
| `insufficient_history` | Records begin on the day wealth reached nisab, so the year may have started earlier | Estimate, and a hint to set the hawl start date |
| `broken` | Majority method with a user start date: wealth fell below nisab | The day it broke |
| `below_nisab` | Net wealth (or wealth on the anniversary) is under the nisab | ₪0, plus the gray-zone notice when the other metal's nisab would apply |
| `missing_metal_price` | No price for the chosen metal at all | Link to add or fetch a price; no figure |

Lines the app cannot value are never guessed: they are listed under *Some accounts are not counted yet* with the reason (`needs_review`, `missing_balance`, `missing_exchange_rate`, `needs_input`).

### 6.4 Precision and rounding

All arithmetic uses `BigDecimal`; amounts are stored as `decimal(19,4)`. No intermediate rounding. The final Zakat is rounded half-up to the currency's minor unit for display only.

### 6.5 Flowchart

```mermaid
flowchart TD
    A[Current.user.finance_accounts.visible] --> B[Remove excluded accounts]
    B --> C[Classify each account]
    C -->|needs review| W1[Warning: classify asset]
    C --> D[Balance at as_of from balances table]
    D --> E[Apply ratio and convert currency]
    E -->|no exchange rate| W2[Warning: rate missing]
    E --> F[Sum zakatable assets]
    F --> G[Deduct debts per debt_method]
    G -->|missing loan data| W3[Warning: enter amount due]
    G --> H[Net wealth = max 0, assets - deductions]
    H --> I{Metal price on or before date?}
    I -- no --> S1[Status: price_missing]
    I -- yes --> J{Net at or above nisab?}
    J -- no --> S2[Status: below_nisab + gray-zone check]
    J -- yes --> K{Hawl status}
    K -- history insufficient --> S3[Status: unconfirmed, show estimate]
    K -- in progress --> S4[Status: expected Zakat]
    K -- complete --> S5[Status: due = net x rate]
```

---

## 7. Technical Architecture and Sure Integration

### 7.1 Existing components used (verified on commit `9463bec`)

| Component | Use in Zakat | Status |
|---|---|---|
| `User#finance_accounts` → `family.accounts.included_in_finances_for(self)` | Account set | Existing |
| `Account` scopes `writable_by`, `accessible_by`, `visible` | Authorization | Existing |
| `Accountable::TYPES` (9 types) | Classification | Existing |
| `balances` table (`account_id`, `date`, `balance`, `currency`; unique per account/date/currency) | Historical balances | Existing |
| `Balance::Materializer` (re-materialises balances from a window start date) | Recalculation after edits | Existing |
| `Entry#sync_account_later` (window from the earliest affected date) | Retroactive changes | Existing |
| `exchange_rates` table; `Money#exchange_to(currency, date:)`; `Money::ConversionError` | Currency conversion | Existing |
| `Loan#monthly_payment` (nil unless fixed rate with term and rate) | Debt deduction | Existing |
| `Investment#tax_treatment` / `TaxTreatable#tax_advantaged?` | Retirement hint (with correction) | Existing |

### 7.2 Added by the Zakat branch

| Component | Purpose | Status |
|---|---|---|
| Migrations `20261204150000_create_zakat_tables`, `20261205010000_create_zakat_payments`, `20261205020000_add_source_to_zakat_metal_prices` | Settings, account usage, metal prices, payments; check constraints and cascading FKs | **Tested** |
| `Zakat::Calculator` | Reads balances, builds the daily series, assembles the result | **Tested** |
| `Zakat::Classifier`, `Zakat::Treatment` | Per-account rule, ratio, sources, default flag | **Tested** |
| `Zakat::DebtDeduction`, `Zakat::Nisab`, `Zakat::Rate`, `Zakat::Hawl` | One class per rule family | **Tested** |
| `Zakat::Result` | Status, amount due, projection, warnings | **Tested** |
| `Zakat::MonthlyBreakdown` | 12 month-end snapshots, anniversary flag, set-aside plan | **Tested** |
| `Zakat::HawlTimeline` | The current Zakat year as 12 lunar months, each marked at/below nisab, with today's position | **Tested** |
| `ZakatLocale` concern, `config/locales/views/zakat/ar.yml` | Arabic, right-to-left Zakat pages chosen per session without changing the rest of the app | **Tested** |
| `Zakat::MetalPriceImporter` | Daily gold/silver prices from market data | **Tested** (provider stubbed) |
| `Zakat::Sources` | Source register used by the UI (IDs match §15) | **Implemented** |
| `ZakatPayment` | Marks an anniversary as paid | **Tested** |
| Controllers `ZakatController`, `Zakat::SettingsController`, `Zakat::AccountSettingsController`, `Zakat::MetalPricesController`, `Zakat::PaymentsController` | Pages and forms, scoped to `Current.user` / `Current.family` | **Tested** |
| Views `app/views/zakat/**`, helper `ZakatHelper`, `hijri_date_controller.js`, sidebar entry | UI | **Implemented** (rendered in controller tests and checked in a browser) |
| `config/locales/views/zakat/en.yml`, `ar.yml` | Every label, rule explanation and status text, in English and Arabic | **Implemented** |
| `lib/tasks/zakat_demo.rake` | `bin/rails zakat:demo` sample household | **Implemented** |

### 7.3 Key design choices

- **Compute on read, do not store results.** Zakat is derived from balances, prices and settings. Storing results would require invalidating them on every change. Computing at request time means any change, historical edits included, is reflected after Sure's own balance sync, with no extra triggers.
- **One balance query** for all accounts at a date, and **one series query** for the hawl window, to avoid N+1 queries.
- **Explainability:** every line in the result carries a `rule_key` (title and one-paragraph reason in `config/locales/views/zakat/en.yml`) and `source_keys` that resolve to the IDs in §15 through `Zakat::Sources`. Each account on the page expands to show the rule, the reason and links to the sources. A *How this was calculated* ledger reads top to bottom (assets, minus debts, net wealth, the nisab as grams × price with the price date and an above/below verdict, × rate, = Zakat) with the sources beside each step, using the figures of the day Zakat fell due; a *Rules in use* card lists every active choice with its sources, and each source code shows its title on hover.
- **The hawl made visible:** a timeline of the current year's twelve lunar months, coloured by whether net wealth reached nisab at each month's end, with a marker for today and both ends dated in Gregorian and Hijri. The caption explains what a dip means under the chosen hawl method.
- **Arabic without touching the rest of the app:** Sure has no Arabic locale or right-to-left support. A toggle on each Zakat page stores the choice in the session; `ZakatLocale` switches `I18n` to Arabic only for the Zakat controllers and the page wrapper gets `dir="rtl"`. Views use logical utilities (`ms-*`, `text-start/end`), amounts and source codes stay left to right, and the Hijri date follows the page language. Adding `ar` to Sure's app-wide language list was avoided because the rest of the app is untranslated.
- **Any currency:** amounts follow the household's main currency (`Family#primary_currency_code`), shown on the page with a link to change it. Accounts and metal prices in other currencies are converted at each day's exchange rate; an account without a rate is listed, never converted 1:1. The demo household uses ILS only because it is set up that way.
- **Defaults are visible, not silent:** when an account has not been classified, the default for its type is used and marked *default — check it*.
- **No new background jobs:** balances are already rebuilt by Sure's account sync after any change.
- **Errors as statuses:** missing price, rate or classification produce explicit statuses rather than exceptions or silent defaults.

---

## 8. Data Model and User Settings

| Table.column | Type | Default | Validation | Purpose | Status |
|---|---|---|---|---|---|
| `zakat_settings.user_id` | uuid FK → users (cascade) | — | unique | One settings row per user | Implemented |
| `zakat_settings.nisab_standard` | string | `gold` | ∈ {gold, silver} | Decision 1 | Implemented |
| `zakat_settings.hawl_method` | string | `hanafi` | ∈ {hanafi, majority} | Decision 2 | Implemented |
| `zakat_settings.year_type` | string | `lunar` | ∈ {lunar, solar} | Decision 3 | Implemented |
| `zakat_settings.debt_method` | string | `due_within_year` | ∈ {due_within_year, no_deduction, full_balance} | Decision 5 | Implemented |
| `zakat_settings.jewelry_zakatable` | boolean | `true` | not null | Decision 6 | Implemented |
| `zakat_settings.hawl_start_date` | date | null | — | Manual hawl start | Implemented |
| `zakat_settings.excluded_account_ids` | uuid[] | `[]` | must belong to `finance_accounts` | Decision 11 | Column implemented; validation proposed |
| `zakat_account_settings.account_id` | uuid FK → accounts (cascade) | — | unique | Per-account classification | Implemented |
| `zakat_account_settings.usage` | string | null | allowed values per account type | Decisions 6–9 | Column implemented; values proposed |
| `zakat_account_settings.zakatable_percent` | decimal(5,2) | null | 0–100 | Decisions 7–8 | Implemented |
| `zakat_account_settings.annual_due_amount` | decimal(19,4) | null | ≥ 0 | Decision 5 | Implemented |
| `zakat_metal_prices.family_id` | uuid FK → families (cascade) | — | — | Family-scoped prices | Implemented |
| `zakat_metal_prices.metal` | string | — | ∈ {gold, silver} | Decision 10 | Implemented |
| `zakat_metal_prices.date` | date | — | not in the future (model) | Decision 10 | Column implemented; rule proposed |
| `zakat_metal_prices.price_per_gram` | decimal(19,4) | — | > 0 | Decision 10 | Implemented |
| `zakat_metal_prices.currency` | string | — | unique with family/metal/date | Decision 10 | Implemented |

| `zakat_metal_prices.source` | string | `manual` | ∈ {manual, market} | Market data never overwrites a manual price | **Tested** |
| `zakat_payments.user_id` | uuid FK → users (cascade) | — | unique with `due_on` | Zakat marked as paid, per user | **Tested** |
| `zakat_payments.due_on` / `paid_on` | date | — | required | Which anniversary, and when it was paid | **Tested** |
| `zakat_payments.amount`, `currency` | decimal(19,4), string | — | amount ≥ 0 | The amount recorded | **Tested** |

Note: `zakat_account_settings` is attached to the **account**, not the user. If two users share an account, one classification applies to both, and only a user with write permission can change it.

---

## 9. Recalculation and Historical Data

| Change | Mechanism | Effect on Zakat |
|---|---|---|
| Add, edit or delete a transaction (any date) | Existing: `Entry#sync_account_later` → `account.sync_later(window_start_date: earliest affected date)` → `Balance::Materializer` rewrites balances from that date | Current result, hawl and every monthly row from that date onward change on next view |
| Import (CSV / provider sync) | Existing account sync re-materialises balances | Same as above |
| Metal price added, fetched or removed | Read at calculation time | Nisab for all dates on/after that price changes (and earlier dates when it is the earliest price) |
| Zakat marked as paid / undone | `zakat_payments` read at calculation time | Page moves to the next anniversary / back |
| Exchange rate added | Read at calculation time | Previously excluded lines are included |
| Classification change | Read at calculation time | Immediate |
| Setting change | Read at calculation time | Immediate |
| Ownership share | Not modelled | Exclude the account, or enter your share as its percentage |

This is proved end to end, without stubs, in `test/models/zakat/recalculation_test.rb`: it creates real entries, rebuilds balances with Sure's `Balance::Materializer`, then covers all four kinds of change. **Add:** an expense six months back drops the result below nisab and only the months after it change. **Edit:** a past entry whose amount and date change moves the result and the affected months. **Delete:** removing the expense makes Zakat due again. **Import:** back-dated rows from a published CSV `TransactionImport` lower the result. It also marks a year as paid.

Because nothing is cached, there is no stale-result risk beyond the time Sure's own background sync takes to finish. During that window, the page shows the last materialised balances.

---

## 10. Testing and Validation Strategy

Framework: Rails Minitest with fixtures (repository convention; fixtures `accounts(:depository|:investment|:crypto|:property|:vehicle|:other_asset|:credit_card|:loan|:other_liability)` in family `dylan_family` exist).

### 10.1 Traceability matrix

| Rule / requirement | Test file | Scenarios |
|---|---|---|
| D1 nisab | `test/models/zakat/nisab_test.rb`, `recalculation_test.rb` | 85 g / 595 g; latest price on or before the date; earliest price as estimate; no price |
| D2 hawl | `test/models/zakat/hawl_test.rb`, `recalculation_test.rb` | Hanafi dip; majority dip; total loss; insufficient history; manual start; broken date; due on anniversary; price entered today keeps the start |
| D3 rate | `test/models/zakat/rate_test.rb` | 2.5% / 354 days; 2.577% / 365 days |
| D4 acquired wealth | `test/models/zakat/calculator_test.rb`, `hawl_test.rb` | Money received mid-year joins the year |
| D5 debts | `test/models/zakat/debt_deduction_test.rb`, `calculator_test.rb` | Card; 12 loan payments; entered yearly amount capped at balance; needs input; three policies |
| D6–D9 classification | `test/models/zakat/classifier_test.rb` | Jewelry on/off; gold savings; trading/long-term (securities only, needs %); crypto default; 401(k) default; property/vehicle default; other asset needs review; IIFA 28/121 cited correctly |
| D10 prices | `test/models/zakat_metal_price_test.rb`, `metal_price_importer_test.rb`, `controllers/zakat/metal_prices_controller_test.rb` | Validations; oz→g and USD→EUR conversion; manual prices kept; provider failure; cross-family 404 |
| D11 authorization | `controllers/zakat*_test.rb`, `account_settings_controller_test.rb`, `payments_controller_test.rb`, `recalculation_test.rb` | Read-only share cannot reclassify (404); other family 404; excluded IDs filtered; another member sees none of this user's accounts; payments private |
| D12 monthly | `test/models/zakat/monthly_breakdown_test.rb`, `recalculation_test.rb` | 12 rows; back-dated expense changes later months only; set-aside plan |
| Add / edit / delete / import | `recalculation_test.rb` | Back-dated add; edit of amount and date; delete; CSV import published |
| Hawl timeline | `test/models/zakat/hawl_timeline_test.rb` | Year ending on the anniversary; running year with today marker; month below nisab; no gaps; nothing to draw |
| Arabic and currency | `test/controllers/zakat_controller_test.rb` | Arabic RTL kept across Zakat pages; rest of app unchanged; unknown choice ignored; household currency shown |
| Existing features | full suite | See 10.3 |

### 10.2 Commands

```bash
bin/rails test test/models/zakat/          # Zakat unit tests
bin/rails test test/controllers/zakat*     # authorization
bin/rails test                              # full regression
bin/rubocop app/models/zakat app/controllers/zakat*
bundle exec erb_lint app/views/zakat
npx biome check app/javascript/controllers/hijri_date_controller.js
bin/brakeman --no-pager
```

### 10.3 Verified results

| Run | Date | Result |
|---|---|---|
| Zakat models and controllers (`test/models/zakat`, `test/controllers/zakat`, importer, payments) | 2026-12-05 | `102 runs, 241 assertions, 0 failures, 0 errors, 0 skips` |
| Full suite, `feature/zakat` | 2026-12-05 | `20377 runs, 122448 assertions, 0 failures, 8 errors, 10 skips` |
| Full suite, `main` (same machine, for comparison) | 2026-12-05 | `20275 runs, 122147 assertions, 2 failures, 8 errors, 10 skips` |
| Rubocop (Zakat Ruby files), erb_lint (`app/views/zakat`), Biome 1.9.3 (`hijri_date_controller.js`), i18n-tasks missing keys (en) | 2026-12-05 | no offenses |
| Brakeman | 2026-12-05 | 0 security warnings |

The full suite adds 102 Zakat tests and introduces no new failures. The 8 errors are `release_notes_workflow_test`, which needs Node.js on the machine; they appear on `main` too. `main`'s 2 failures (`provider_import_adapter_test`) did not recur in the latest branch run, and an earlier one-off failure of `sync_test.rb:77` passed on two reruns, so both are timing-dependent.

---

## 11. Supported and Unsupported Cases

| Case | Status |
|---|---|
| Cash and bank accounts, in any currency with an exchange rate | **Supported** |
| Gold / silver kept as savings | **Supported** |
| Worn jewelry under both opinions | **Supported** (setting) |
| Investments held to sell, at market value | **Supported** (default for brokerage accounts, marked as default) |
| Long-term shares at a user-entered zakatable % | **Supported**; % applies to securities only, cash in the account counts in full; the % itself is the user's estimate |
| Crypto at market value | **Supported** as a documented position (scholars differ) |
| Retirement: excluded / what can be withdrawn | **Supported**; tax-deferred and pension subtypes default to excluded |
| Property and vehicles: personal / rented / held to sell | **Supported**; default personal use |
| Debts: due in 12 months / full balance / not deducted | **Supported**; variable-rate loans need the yearly amount entered |
| Hawl: Hanafi / majority, lunar / solar, repeating anniversaries | **Supported**; needs daily balances back to the start of the year |
| Amount owed on the anniversary's wealth, mark as paid | **Supported** |
| Gold / silver prices: manual or fetched from market data | **Supported**; market prices are COMEX futures, close to but not the same as spot |
| Gray zone between gold and silver nisab | **Supported** (notice) |
| Monthly breakdown and set-aside suggestion | **Supported** as estimates |
| Hijri dates | **Display only** (browser `Intl`, Umm al-Qura) |
| Arabic interface for the Zakat pages | **Supported** (toggle per session, right to left); the rest of Sure stays in its own language |
| Any household currency | **Supported** (amounts in the family's main currency; other currencies converted per day) |
| Joint ownership shares | **Unsupported** (counted in full for each user who includes the account; exclude it or enter a percentage) |
| Separate hawl for each new deposit | **Unsupported** (Hanafi aggregation is used) |
| Unpaid Zakat for anniversaries before the latest one | **Unsupported** (only the latest anniversary is shown) |
| Receivables (money owed to the user) | **Unsupported** |
| Zakat al-Fitr, livestock, crops, minerals | **Unsupported** |
| Corporate / business Zakat | **Unsupported** |
| Unlawful wealth | **Unsupported** |
| Calendar-exact Hijri anniversaries | **Unsupported** (fixed 354/365 days) |
| Past days use today's classification, debts and exchange rate when checking the hawl | **Known approximation** |

## 12. Decision Validation and Correction Log

| Decision | Original claim | Identified issue | Corrected approach | Evidence | Impact |
|---|---|---|---|---|---|
| 1 | Gold default "per AAOIFI SS 35" | Not verifiable; SS 35 addresses institutions | Default justified by Jordan Iftaa' and al-Qaradawi; silver supported by al-Taʾwil | [S09][S12][S13][S14] | Docs and UI wording |
| 1 | Nisab check | Equality not specified | `>=` (equal counts) | — | Test added |
| 2 | Hanafi breaks only at zero | Total-loss rule only partially verified | Adopted with complete-depletion safeguard; see [S32] | [S19][S20] | None |
| 3 | AAOIFI "clause 3/2/4" | Clause number unverified | 2.577% cited without clause number | [S15][S16] | Docs only |
| 5 | Uthman's report supports 12-month rule | The report supports deducting debts, not the 12-month window | 12-month policy labelled contemporary analogy to an institutional method | [S05][S15][S21] | Docs wording |
| 5 | Option (c) "the fairest" | Unsupported superlative | Removed | — | Docs |
| 6 | Majority example: ₪500 | Skips the nisab check (₪20,000 < ₪25,500) | ₪0 unless other wealth reaches the nisab | [S22] | Example and test |
| 6 | Jewelry hadith uncontested | Al-Tirmidhi's critique not mentioned | Both evidence and critique documented | [S03] | Docs |
| 8 | `tax_advantaged?` identifies retirement | Also true for ISA, TFSA, HSA, 529 | Explicit retirement-subtype list; user can reclassify | Repository | **Adopted design requirement** |
| 9 | Samura hadith as evidence | Graded weak by al-Albani | Consensus on trade goods used instead | [S07][S08] | Docs |
| 9 | Land "intended for sale later" = trade | Later intention ≠ trade acquisition | Usage asked explicitly; trade only if acquired for resale | [S08] | UI help text |
| 10 | Warning after 45 days | Arbitrary threshold | Always show price date/age; label estimate when dates differ | — | **Adopted design requirement** |
| 11 | View-only share excluded | Sure includes by `include_in_finances`, not permission | Documented actual behaviour | Repository | Tests |
| 11 | — | Joint accounts counted in full for each user | Disclosed limitation; ownership share proposed | Repository | **Adopted design requirement** |
| 7 | — | Cash inside long-term accounts gets the ratio | Disclosed limitation | — | Docs |

---

## 13. Hackathon Requirements Traceability

| Requirement | Decisions | Component | Doc section | Test |
|---|---|---|---|---|
| See expected Zakat from records | 1–9 | `Zakat::Calculator`, `ZakatController#show` | §5, §6 | calculator_test, recalculation_test |
| Explain each amount and rule | all | `rule_key`/`source_keys` + locale texts + `Zakat::Sources`; calculation ledger; hawl timeline; rules-in-use card | §5, §7.3 | classifier_test, hawl_timeline_test, controller tests |
| Update on add/edit/delete/import, incl. earlier months | 2, 12 | compute on read + Sure's balance sync | §9 | recalculation_test (add, edit, delete, CSV import) |
| Monthly breakdown (nice to have) | 12 | `Zakat::MonthlyBreakdown` | §5 D12 | monthly_breakdown_test, recalculation_test |
| Keep existing features working | — | No change to existing models' behaviour beyond two associations and one nav item | §7 | full suite (§10.3) |
| Keep permission rules | 11 | `finance_accounts`, `writable_by`, `Current.family`, `Current.user.zakat_payments` | §5 D11 | controller tests |
| Migrations, tests, docs | — | 3 migrations, tests, this file | §8, §10 | — |
| Sources, assumptions, limits | all | UI source links, *What this does not cover* panel | §11, §12, §15 | — |

## 14. Live Demo and Technical Discussion Guide

Prepare: `bin/rails zakat:demo` shortly before the demo (it rebuilds the household with today's dates), then sign in as `majdi@demo.com` / `12345678`. The children's savings accounts are excluded from Majdi's Zakat in Settings, which shows the exclusion feature.

| Time | Content | Presenter |
|---|---|---|
| 0:00–1:00 | Research: nisab (85 g gold / 595 g silver) and hawl evidence; where scholars differ, the app exposes a setting with sources; corrections made while verifying (weak Samura hadith replaced by consensus; IIFA 28/121 swapped back; 2.577% exact) | Nada |
| 1:00–2:30 | Zakat page: *Zakat due* for the year that ended on the anniversary (with Hijri date); the **hawl timeline** (12 lunar months at or above nisab); the *How this was calculated* ledger, hover a source code; expand an account for its rule and source. Switch Hanafi → majority or gold → silver and show the change; the gray-zone notice. Press **العربية** for 15 seconds: the same page in Arabic, right to left | Menna |
| 2:30–3:30 | Recalculation: add an expense dated six months ago → after sync the status, the timeline and the monthly table change from that month on; delete it → back. Settings: *Fetch a year of prices* (market data), classify the pension as withdrawable at 70% | Menna |
| 3:30–4:30 | Architecture: compute on read (nothing to invalidate), reuse of balances, exchange rates, Yahoo Finance provider and `finance_accounts`/`writable_by`; tests including the end-to-end recalculation test; a view-only member gets 404 when classifying | Menna |
| 4:30–5:00 | Limits stated plainly (§11) and next steps | Nada |

**Likely questions**

| Question | Answer |
|---|---|
| Why not store Zakat results? | Results depend on balances, prices and settings; computing on read makes every change, including historical edits, correct without invalidation logic. |
| Why gold by default? | Adopted by the Jordanian Iftaa' Department and argued for by al-Qaradawi; silver is one setting away and the gray zone shows its effect. |
| Is the 12-month debt rule a classical ruling? | No. It is a contemporary method by analogy to AAOIFI's institutional net-assets approach; the classical Shafiʿi and Hanafi positions are offered as alternatives. |
| How do you protect other users' data? | Every query starts from `Current.user.finance_accounts` or `Current.family`; classification requires `writable_by`; tests cover cross-user and cross-family access. |
| What if data is missing? | The app returns an explicit status (`missing_metal_price`, `insufficient_history`) or lists the account under *not counted yet* (`needs_review`, `needs_input`, `missing_exchange_rate`) instead of guessing. |
| Where do gold prices come from? | Market data through Sure's own Yahoo Finance provider (no key), converted to grams and the family currency per day; or typed in. Manual prices always win. |
| Why is the amount based on the anniversary and not today? | Zakat is owed on what was held when the year completed; today's figure is shown separately as the projection for next year. |
| Why shekels? | They are not built in. Zakat uses the household's main currency set in Sure's preferences; the demo household is in ILS. Change it and every amount, nisab and price follows. |
| Why only the Zakat pages in Arabic? | Sure has no Arabic or right-to-left support. Translating the whole app was out of scope, so the choice applies to the Zakat pages and leaves the rest unchanged. |
| Can a user mix schools, for example Hanafi hawl with the majority view on jewelry? | Yes: each setting is a separate issue, and following different schools in separate issues is not prohibited talfiq [S38]. Choosing the easiest option in every setting only to lower the amount is not allowed [S39]; the settings page says so (§5, *Choosing rules from different schools*). |
| What about joint accounts? | Disclosed limitation: counted in full for each user who includes them; manual exclusion is available. |

---

## 15. Centralized Source Register

Timestamps are access times reported in the supplied draft on 2026-12-04, Asia/Hebron (UTC+02:00), not newly measured. New or replacement URLs without recorded access times are explicitly marked. No source is independently certified by this revision.

| ID | Type | Author / Institution | Title | Location | Publication date | Supported claim | URL | Accessed at | Status |
|---|---|---|---|---|---|---|---|---|---|
| <a id="s01"></a>S01 | Hadith | Abu Dawud | *Sunan Abi Dawud* | Book of Zakat, no. 1573; graded sahih (al-Albani) | — | Nisab 200 dirhams / 20 dinars; no Zakat until a year passes | https://sunnah.com/abudawud:1573 | 2026-12-04T17:08+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s02"></a>S02 | Hadith | Ibn Majah | *Sunan Ibn Majah* | Book 8 (Zakat), ch. "One who acquires wealth", no. 1792; hasan (Darussalam; individual grader not identified on the cited page) | — | No Zakat until a year passes | https://sunnah.com/ibnmajah:1792 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s03"></a>S03 | Hadith | Abu Dawud | *Sunan Abi Dawud* | Book of Zakat, no. 1563; hasan (al-Albani). Al-Tirmidhi commentary tracked separately in S31 | — | Zakat asked about worn gold bangles | https://sunnah.com/abudawud:1563 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s04"></a>S04 | Athar | Malik ibn Anas | *al-Muwatta'* | Book 17 (Zakat), reports of ʿAʾisha and Ibn ʿUmar on jewelry | — | No Zakat paid on worn jewelry by these Companions | https://sunnah.com/urn/505900 · https://www.sunnah.com/urn/505910 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s05"></a>S05 | Athar | Malik ibn Anas | *al-Muwatta'* | Book 17 (Zakat), report of ʿUthman via al-Saʾib ibn Yazid | — | Settle debts, then pay Zakat on the remainder | https://sunnah.com/urn/505960 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s06"></a>S06 | Hadith | al-Bukhari; Muslim | *Sahih al-Bukhari*; *Sahih Muslim* | Bukhari 1464; Muslim 982 | — | No Zakat on a Muslim's horse or slave (personal use) | https://sunnah.com/bukhari:1464 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s07"></a>S07 | Hadith | Abu Dawud | *Sunan Abi Dawud* | Book of Zakat, no. 1562; da'if (al-Albani) | — | Samura report on trade goods is weak | https://sunnah.com/abudawud/9/7 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s08"></a>S08 | Encyclopedia (classical citations) | Dorar al-Saniyya | Fiqh Encyclopedia: hawl for trade goods | feqhia/2180, citing Ibn al-Mundhir, *al-Ijmaʿ* p. 102 | — | Consensus: trade goods zakatable after a hawl; Maliki trader distinction | https://dorar.net/feqhia/2180 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s09"></a>S09 | Fatwa | General Iftaa' Department of Jordan | Fatwa No. 854 | 22-07-2010 | 2010-07-22 | 85 g gold (20 × 4.25 g), majority contemporary view, adopted by the Department; 96 g per *al-Fiqh al-Manhaji* | https://www.aliftaa.jo/en-fatwas/854 | 2026-12-04T17:44+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s10"></a>S10 | Encyclopedia | Dorar al-Saniyya | Fiqh Encyclopedia: nisab of gold and silver | feqhia/2153, citing Ibn Uthaymeen | — | 595 g silver (200 × 2.975 g) | https://dorar.net/feqhia/2153 | 2026-12-04T17:08+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s11"></a>S11 | Institution | National Zakat Foundation (UK) | Nisab | — | — | Alternative conversion 87.48 g / 612.36 g; school attribution not verified | https://nzf.org.uk/nisab | 2026-12-04T17:08+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s12"></a>S12 | Scholarly book | Yusuf al-Qaradawi, trans. Monzer Kahf | *Fiqh al-Zakah*, Vol. I | Ch. 3 "Zakah on Gold and Silver"; King Abdulaziz University, Jeddah | 2000 | Nisab of paper money; gold and silver thresholds no longer equal in value | https://www.islamicstudies.info/literature/fiqhalzakah_vol1.pdf | 2026-12-04T17:48+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s13"></a>S13 | Fatwa | Dr. Muhammad al-Taʾwil, trans. Abdullah bin Hamid Ali | "Why Silver Should Be the Basis for Appraising Zakat on Paper Money" | — | 2001 (fatwa) | Silver standard for money | https://binhamidali.com/2022/12/05/zakat-on-cash-and-its-latest-developments/ | Not recorded for replacement URL | Team research reference; not independently rechecked in this edition |
| <a id="s14"></a>S14 | Standard | AAOIFI | Shari'ah Standard No. 35 — Zakah | Standard page; scope statement | — | Standard exists; scope is the Zakah base of Islamic financial institutions; text member-only | https://aaoifi.com/ss-35-zakah/?lang=en · https://cis.aaoifi.com/ru/?p=1727 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s15"></a>S15 | Standard (transcription) | AAOIFI via IslamicMarkets | SS 35 transcription | Net assets method; solar-year rate | — | 2.577% for solar year; deduct liabilities payable during the financial year (institutions) | https://islamicmarkets.com/publications/zakah-scope-of-standard | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s16"></a>S16 | Institution | National Zakat Foundation (UK) | Can a solar year be used for Zakat calculation? | — | — | Solar year permitted per AAOIFI at 2.577%; NZF advises lunar | https://nzf.org.uk/knowledge/can-a-solar-year-be-used-for-zakat-calculation/ | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s17"></a>S17 | Fatwa site | IslamOnline Fiqh | Calculating Zakah on the solar calendar | — | — | Add 11/354 to the rate → 2.577% | — (withdrawn; use S15 and S16) | 2026-12-04T17:53+02:00 | Withdrawn; not evidence |
| <a id="s18"></a>S18 | Encyclopedia | Dorar al-Saniyya | Fiqh Encyclopedia: passage of the hawl | feqhia/2113, citing al-Qurtubi and Ibn Taymiyya | — | The hawl is lunar | https://dorar.net/feqhia/2113 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s19"></a>S19 | Classical (quoted) | al-Nawawi, *al-Majmuʿ*, as quoted by IslamOnline Fiqh; Kuwaiti Fiqh Encyclopedia | Nisab during the hawl | — | — | Majority: nisab throughout the year; Abu Hanifa: start and end | https://ablibrary.net/book_content/b/3952/20?lang=ar | Not recorded for replacement URL | Team research reference; not independently rechecked in this edition |
| <a id="s20"></a>S20 | Comparative fiqh | ʿAbd al-Rahman al-Jaziri | *al-Fiqh ʿala al-Madhahib al-Arbaʿa* (Shamela ed.) | pp. 537 (hawl), 552 (acquired wealth) | — | Hanafi: nisab at both ends; acquired wealth (profit, inheritance, gift) added to nisab. Maliki: non-trade acquired wealth starts new hawl | https://shamela.ws/book/9849/537 · https://shamela.ws/book/9849/552 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s21"></a>S21 | Fatwa | Egyptian Dar al-Iftaa (Sheikh Hasan Ma'mun) | Positions of the jurists on deducting debt in Zakat | Fatwa 5341 (web record 15928) | 1955-09-08 | Shafiʿi: debt does not prevent Zakat; Hanafi: debt owed to people prevents it | https://www.dar-alifta.org/ar/fatwa/details/15928 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s22"></a>S22 | Encyclopedia | Dorar al-Saniyya | Fiqh Encyclopedia: Zakat on jewelry; prohibited jewelry; gemstones | feqhia/2134, 2136, 2146 | — | Hanafi obligatory vs others; prohibited jewelry zakatable; gems not zakatable | https://dorar.net/feqhia/2134 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s23"></a>S23 | Fiqh academy | International Islamic Fiqh Academy | Resolution 28 (3/4): Zakah on Company Shares | 4th session, Jeddah | 1988-02-06/11 | Zakat on shares; references Resolution 2 (2/2) on rented real estate | https://iifa-aifi.org/en/32294.html | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s24"></a>S24 | Fiqh academy | International Islamic Fiqh Academy | Resolution on Zakah on Shares Owned to Earn their Income (121 (3/13)) | 13th session, Kuwait | 2001-12-22/27 | Zakatable-asset portion; income-only if no zakatable assets | https://iifa-aifi.org/en/32840.html | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s25"></a>S25 | Fatwa | AMJA (Dr. Main Khalid Al-Qudah) | Zakat and the 401k retirement plan | Fatwa 23284 | 2008-07-11 | Withdrawable − penalty − tax = zakatable | https://amjaonline.org/fatwa/en/23284/zakat-and-the-401k-retirement-plan | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s26"></a>S26 | Institution | Zakat Foundation of America | Is Zakat owed on 401(k) plans and IRAs? | — | — | Owed with full, free access; net-withdrawable formula presented | https://www.zakat.org/is-zakat-owed-on-401k-plans-and-individual-retirement-accounts-ira | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s27"></a>S27 | Fatwa | Perlis State Fatwa Committee (Malaysia) | Fatwa concerning Zakat on Bitcoin digital asset | 42nd meeting | 2019-07-14/15 | Bitcoin zakatable as trade goods after hawl and nisab | https://muftiperlis.gov.my/index.php/fatwa-insights/islamic-finance/1471-fatwa-concerning-zakat-on-bitcoin-btc-digital-asset | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s28"></a>S28 | Institution | National Zakat Foundation (UK) | Is there a Zakat levy on one's Bitcoin holdings? | — | — | Bitcoin zakatable (currency ruling) | https://nzf.org.uk/news/is-there-a-zakat-levy-on-ones-bitcoin-holdings/ | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| <a id="s29"></a>S29 | Fatwa | General Iftaa' Department of Jordan | Zakah of shares is based on their kind | Fatwa 3279 | — | Trading vs long-term shares | https://aliftaa.jo/research-fatwas/3279 | Not recorded for replacement URL | Team research reference; not independently rechecked in this edition |
| <a id="s30"></a>S30 | Academic | Zamrud, Jafar & Haddade, *JIEL Ariba* | Analysis of the Indonesian Ulema Council fatwa on Bitcoin | — | 2026-02-14 | Bitcoin declared impermissible by the Indonesian Ulema Council | https://journal.uii.ac.id/JIELariba/article/download/43421/19982/170416 | 2026-12-04T17:53+02:00 | Team research reference; not independently rechecked in this edition |
| — | Classical | al-Kasani; Ibn ʿAbidin; Ibn Qudama | *Badaʾiʿ al-Sanaʾiʿ*; *Radd al-Muhtar*; *al-Mughni* | Cited in original design images | — | — | — | Not accessed | **Unverified — not used as evidence** |

---


### 15.1 Supplementary references

| ID | Reference and direct URL | Supported claim reported in review | Access / status |
|---|---|---|---|
| <a id="s31"></a>S31 | Al-Tirmidhi, Jamiʿ, 637 — https://sunnah.com/tirmidhi:637 | Commentary on weakness of reports in the jewelry chapter; distinguish from later hadith gradings | Access time not recorded; reference identified in review |
| <a id="s32"></a>S32 | Al-Kasani, Bada'i al-Sana'i, vol. II, linked edition p. 16 — https://ablibrary.net/book_content/b/1879/16 | Complete depletion interrupts the Hanafi hawl | Access time not recorded; reference identified in review |
| <a id="s33"></a>S33 | Al-Nawawi, Al-Majmuʿ — https://www.islamweb.com/ar/library/content/14/3479/ | Acquisition by exchange with commercial intent under the cited Shafi'i approach; not universal consensus | Access time not recorded; reference identified in review |
| <a id="s34"></a>S34 | IIFA Resolution 2 (2/2) — https://iifa-aifi.org/en/32196.html | Rental property principal excluded; rental proceeds subject to applicable Zakat conditions | Not recorded; team-reported check |
| <a id="s35"></a>S35 | Indonesian Ulema Council, 2021 decision — https://mui.or.id/baca/berita/keputusan-fatwa-hukum-uang-kripto-atau-cryptocurrency | Disagreement about cryptocurrency classification and permissibility, not a Zakat formula | Access time not recorded; reference identified in review |
| <a id="s36"></a>S36 | Dorar, prohibited jewelry — https://dorar.net/feqhia/2136 | Distinguish prohibited from permissible jewelry | Access time not recorded; reference identified in review |
| <a id="s37"></a>S37 | Dorar, gemstones — https://dorar.net/feqhia/2146 | Gemstone treatment requires precise passage verification | Access time not recorded; supplementary reference only |
| <a id="s38"></a>S38 | Egyptian Dar al-Iftaa, research "التلفيق بين المذاهب الفقهية" (2013-01-14) — https://www.dar-alifta.org/ar/fatwaresearch/details/2393 | Definition of talfiq; following different schools in separate issues is not talfiq; conditions for talfiq within one act | Read on 2026-12-05 |
| <a id="s39"></a>S39 | IIFA Resolution 70 (1/8), Exemption and its Ruling, 8th session, Brunei (1993-06-21/27) — https://iifa-aifi.org/en/32460.html | Taking easier opinions is permitted within limits, not out of mere desire; cases where talfiq is forbidden | English page read on 2026-12-05; the Arabic page link returned 404 |
| <a id="s40"></a>S40 | Ibn Baz, *Majmuʿ Fatawa* 14/138, "كيفية إخراج الزكاة من الرواتب" — https://binbaz.org.sa/fatwas/5785 (also 14/36 at /fatwas/5710 and 14/143 at /fatwas/5789) | Each saved amount has its own year by default; paying Zakat on all of it at the first anniversary counts as early payment and is permitted, "بل ذلك أفضل" | Read on 2026-12-05 |
| <a id="s41"></a>S41 | IIFA Resolution 21 (9/3), Shariah Rulings on Paper Money — https://iifa-aifi.org/en/32270.html | Paper money is money in its own right and takes the rulings of gold and silver, including Zakat | Title and resolution confirmed on 2026-12-05 |

### 15.2 Final design safeguards

These safeguards are adopted requirements of this specification, not claims of implemented behavior or scholarly consensus. Where an earlier example conflicts with this section, these requirements take precedence.

| Decision | Required clarification or safeguard | Acceptance test |
|---|---|---|
| D1 | Gold default is a product choice supported by the reported Jordanian and al-Qaradawi positions, not mandated by AAOIFI. Re-evaluate hawl independently for the silver alternative. | Silver threshold met but silver hawl incomplete: show conditional estimate, not due. |
| D2 | Require elapsed hawl duration, sufficient history, and distinguish actual depletion from net wealth after debt deductions. Missing historical prices or balances make continuity uncertain. | One day above nisab is not a completed hawl; one account at zero does not reset aggregate wealth. |
| D3 | Fixed 354/365 days and 2.577% are MVP approximations; calendar anniversaries and leap-year rate are outside the fixed-day MVP and require further verification before implementation. | Lunar and solar examples match documented rates; leap-year limitation visible. |
| D4 | Annual aggregation of newly acquired wealth follows the adopted Hanafi policy even if continuous-nisab checking is selected. Explain this hybrid explicitly. | New salary included once; transfer between owned accounts does not create new wealth. |
| D5 | Twelve-month debt deduction is a product adaptation, not a limit stated by the report of Uthman. Confirm eligible principal and treatment of interest separately; do not assume every credit-card balance is immediately due. | Missing principal schedule or eligibility produces needs_input rather than guessed deduction. |
| D6 | Jewelry exemption applies only to qualifying permissible personal jewelry. The example with 20,000 ILS remaining is below a 25,500 ILS gold nisab unless other eligible assets raise the total; 500 ILS is conditional. | Exempt jewelry leaves wealth below nisab: zero due; prohibited jewelry not silently exempted. |
| D7 | Separate cash from securities; apply long-term ratio only to securities, with an explicitly defined denominator. IIFA 28 and 121 contain conditional income-only approaches; document as unsupported alternative, not universal rule. NZF Bitcoin opinion does not establish a rule for all tokens. Perlis uses a different valuation method (reported lowest annual unit value plus profits); not evidence for current-market valuation. | 10,000 cash + 90,000 securities at 30% = 37,000 eligible before other adjustments. Missing breakdown blocks confirmation. |
| D8 | Tax treatment alone does not establish withdrawal restrictions. Confirm actual access and net withdrawable amount. | Accessible retirement account flagged for review rather than automatically exempted. |
| D9 | A later decision to sell a personal asset does not automatically establish trade inventory under the cited Shafi'i approach; ask acquisition purpose and flag disputed cases. Rental income is counted once, subject to applicable conditions. | Personal home listed for sale is not automatically classified as trade stock. |
| D10 | Use pure-metal prices, positive values, and latest observation on or before calculation date. A 45-day warning is a technical freshness policy, not a religious rule. Missing selected price or FX blocks confirmed results. | Future price ignored; stale price labeled estimate; missing alternative price does not block selected standard. |
| D11 | Authorization is not ownership. Shared accounts require confirmed beneficial ownership shares or explicit manual exclusion/review; never present duplicated full balances as confirmed individual Zakat. | Two 50% owners of 100,000 each have 50,000 eligible before other adjustments. |
| D12 | Monthly snapshots are not additive obligations; no division by zero at maturity. Historical lookback must cover the hawl preceding each snapshot, not merely the displayed 12 months. | Historical edit refreshes affected snapshots; missing history yields uncertainty. |

**Documentation status:** Final research and design specification for repository publication. Source access records and implementation labels describe the supplied research and repository snapshot; no new independent repository inspection or test execution is claimed. Do not present a confirmed amount when material inputs are missing.

