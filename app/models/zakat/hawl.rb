# Decides whether a full Zakat year (hawl) has passed (decision 2 in docs/zakat.md).
#
# Hanafi (the default): nisab is needed when the year starts and when it ends;
# a dip below nisab in between does not break the year unless the wealth is
# lost entirely. Majority (Shafi'i, Hanbali, Maliki): wealth must stay at or
# above nisab on every day of the year.
#
# Wealth that arrives during the year joins the same year (decision 4): only the
# total on each day is read, never where each amount came from.
class Zakat::Hawl
  Result = Data.define(:state, :started_on, :completes_on, :broken_on) do
    def complete?
      state == :complete
    end

    def days_left(as_of)
      (completes_on - as_of).to_i if completes_on
    end
  end

  # wealth_by_date: net zakatable wealth for each day, oldest first.
  # nisab_on: returns the nisab amount for a date, or nil when no price is known.
  def initialize(wealth_by_date:, nisab_on:, method:, days:, as_of:, start_date: nil)
    @wealth_by_date = wealth_by_date
    @nisab_on = nisab_on
    @method = method.to_s
    @days = days
    @as_of = as_of
    @start_date = start_date
  end

  def result
    @result ||= evaluate
  end

  private
    attr_reader :wealth_by_date, :nisab_on, :method, :days, :as_of, :start_date

    def evaluate
      return finish(:insufficient_history) if dates.empty?
      return finish(:below_nisab) unless meets_nisab?(as_of)

      start = start_date || automatic_start
      return finish(:below_nisab) if start.nil?
      return finish(:insufficient_history, started_on: start) if start < dates.first

      broken_on = first_break_since(start)
      return finish(:broken, started_on: start, broken_on: broken_on) if broken_on

      completes_on = start + days
      return finish(:complete, started_on: start, completes_on: completes_on) if completes_on <= as_of
      # Records begin on the start date, so the year may have begun earlier.
      return finish(:insufficient_history, started_on: start, completes_on: completes_on) if start_date.nil? && start == dates.first

      finish(:in_progress, started_on: start, completes_on: completes_on)
    end

    def automatic_start
      if majority?
        last_below = dates.reverse.find { |date| below_nisab?(date) }
        last_below ? next_date(last_below) : dates.first
      else
        last_lost = dates.reverse.find { |date| wealth_by_date[date] <= 0 }
        dates.find { |date| (last_lost.nil? || date > last_lost) && meets_nisab?(date) }
      end
    end

    def first_break_since(start)
      return start unless meets_nisab?(start) || nisab_unknown?(start)

      dates.find do |date|
        date > start && (majority? ? below_nisab?(date) : wealth_by_date[date] <= 0)
      end
    end

    def meets_nisab?(date)
      nisab = nisab_for(date)
      nisab.present? && wealth_by_date.fetch(date, 0) >= nisab
    end

    # Only a known price can show that wealth fell below nisab.
    def below_nisab?(date)
      nisab = nisab_for(date)
      nisab.present? && wealth_by_date.fetch(date, 0) < nisab
    end

    def nisab_unknown?(date)
      nisab_for(date).nil?
    end

    def nisab_for(date)
      @nisab_cache ||= {}
      @nisab_cache.fetch(date) { @nisab_cache[date] = nisab_on.call(date) }
    end

    def next_date(date)
      dates.find { |d| d > date }
    end

    def dates
      @dates ||= wealth_by_date.keys.select { |date| date <= as_of }.sort
    end

    def majority?
      method == "majority"
    end

    def finish(state, started_on: nil, completes_on: nil, broken_on: nil)
      Result.new(state: state, started_on: started_on, completes_on: completes_on, broken_on: broken_on)
    end
end
