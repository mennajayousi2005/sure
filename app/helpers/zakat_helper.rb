module ZakatHelper
  STATUS_TONES = {
    due: :warning, paid: :success, in_progress: :info, insufficient_history: :neutral,
    broken: :warning, below_nisab: :neutral, missing_metal_price: :error
  }.freeze

  # Sources behind each choice on the settings page, keyed by setting and value.
  SETTING_SOURCES = {
    nisab_standard: { "gold" => %i[abudawud_1573 jordan_854 qaradawi_paper_money], "silver" => %i[abudawud_1573 dorar_silver_nisab] },
    hawl_method: { "hanafi" => %i[jaziri_hawl kasani_depletion], "majority" => %i[nawawi_hawl] },
    year_type: { "lunar" => %i[ibnmajah_1792 dorar_lunar_hawl], "solar" => %i[aaoifi_35 nzf_solar] },
    debt_method: {
      "due_within_year" => %i[muwatta_debts aaoifi_35], "full_balance" => %i[muwatta_debts dar_alifta_debts],
      "no_deduction" => %i[dar_alifta_debts]
    },
    jewelry_zakatable: { true => %i[abudawud_1563 dorar_jewelry], false => %i[muwatta_jewelry dorar_jewelry] }
  }.freeze

  def zakat_money(amount, currency)
    return "—" if amount.nil?

    Money.new(amount, currency).format
  end

  def zakat_status_pill(status)
    render DS::Pill.new(label: t("zakat.statuses.#{status}"), tone: STATUS_TONES.fetch(status, :neutral), marker: false, size: :md)
  end

  def zakat_rule_title(rule_key)
    t("zakat.rules.#{rule_key}.title")
  end

  def zakat_rule_detail(rule_key)
    t("zakat.rules.#{rule_key}.detail")
  end

  def zakat_sources(keys)
    Zakat::Sources.for(keys)
  end

  def zakat_setting_sources(setting_name, value)
    Zakat::Sources.for(SETTING_SOURCES.dig(setting_name, value))
  end

  def zakat_source_links(keys)
    links = zakat_sources(keys).map do |source|
      link_to source.url, target: "_blank", rel: "noopener", class: "text-xs font-medium text-link hover:underline", dir: "ltr",
              aria: { label: "#{source.ref}: #{source.title}" } do
        # Trimmed so the comma sits right after the reference.
        render(DS::Tooltip.new(text: source.title, as: :span, trigger_content: source.ref)).to_s.strip.html_safe
      end
    end
    safe_join(links, ", ")
  end

  # A Gregorian date followed by its Hijri date, filled in by the browser.
  def zakat_date(date)
    return "—" if date.nil?

    safe_join([ l(date, format: :long), tag.span(class: "text-secondary", data: { controller: "hijri-date", hijri_date_date_value: date.iso8601 }) ])
  end

  def zakat_percent(ratio)
    number_to_percentage(ratio.to_d * 100, precision: 0)
  end
end
