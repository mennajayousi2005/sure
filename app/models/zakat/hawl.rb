# Decides whether a full Zakat year (hawl) has passed, and on which day Zakat
# fell due (decision 2 in docs/zakat.md).
#
# Hanafi (the default): nisab is needed when the year starts and when it ends;
# a dip below nisab in between does not break the year. Only losing the wealth
# entirely does, and that is judged on assets alone, because debts owed today
# do not prove the money was gone (safeguard D2).
# Majority (Shafi'i, Hanbali, Maliki): wealth must stay at or above nisab on
# every day of the year.
#
# Wealth that arrives during the year joins the same year (decision 4): only the
# total on each day is read, never where each amount came from.
#
# Years repeat from the day the hawl started: Zakat falls due on each
# anniversary (start + n years). The latest anniversary on or before as_of is
# due_on; the one after it is next_due_on.
class Zakat::Hawl
  Result = Data.define(:state, :started_on, :completes_on, :broken_on, :due_on, :next_due_on) do
    def initialize(state:, started_on: nil, completes_on: nil, broken_on: nil, due_on: nil, next_due_on: nil)
      super
    end

    def complete?
      state == :complete
    end

    def days_left(as_of)
      target = next_due_on || completes_on
      (target - as_of).to_i if target
    end
  end

  # wealth_by_date: net zakatable wealth for each day, oldest first.
  # gross_by_date: zakatable assets before debts, used to spot total loss.
  # nisab_on: returns the nisab amount for a date, or nil when no price is known.
  def initialize(wealth_by_date:, nisab_on:, method:, days:, as_of:, start_date: nil, gross_by_date: nil)
    @wealth_by_date = wealth_by_date
    @gross_by_date = gross_by_date || wealth_by_date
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
    attr_reader :wealth_by_date, :gross_by_date, :nisab_on, :method, :days, :as_of, :start_date

    def evaluate
      return finish(:insufficient_history) if dates.empty?

      start = start_date || automatic_start
      return finish(:below_nisab) if start.nil?
      # A start date the user chose before their first record is trusted as the
      # anniversary; the records can only be checked from the day they begin.
      broken_on = first_break_since([ start, dates.first ].max)
      return finish(:broken, started_on: start, broken_on: broken_on) if broken_on

      years = ((as_of - start).to_i / days)
      if years.zero?
        return finish(:below_nisab, started_on: start, completes_on: start + days) unless meets_nisab?(as_of)
        # Records begin on the start date, so the year may have begun earlier.
        return finish(:insufficient_history, started_on: start, completes_on: start + days) if start_date.nil? && start == dates.first

        return finish(:in_progress, started_on: start, completes_on: start + days)
      end

      due_on = start + years * days
      next_due_on = due_on + days
      # Hanafi needs nisab again on the day the year ends; the majority rule
      # already checked every day through first_break_since.
      return finish(:below_nisab, started_on: start, due_on: due_on, next_due_on: next_due_on) unless meets_nisab?(due_on)

      finish(:complete, started_on: start, completes_on: due_on, due_on: due_on, next_due_on: next_due_on)
    end

    def automatic_start
      if majority?
        last_below = dates.reverse.find { |date| below_nisab?(date) }
        start = last_below ? next_date(last_below) : dates.first
        start if start && meets_nisab?(start)
      else
        last_lost = dates.reverse.find { |date| lost?(date) }
        dates.find { |date| (last_lost.nil? || date > last_lost) && meets_nisab?(date) }
      end
    end

    def first_break_since(start)
      return start unless meets_nisab?(start) || nisab_unknown?(start)

      dates.find do |date|
        date > start && (majority? ? below_nisab?(date) : lost?(date))
      end
    end

    def lost?(date)
      gross_by_date.fetch(date, 0) <= 0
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

    def finish(state, **attributes)
      Result.new(state: state, **attributes)
    end
end
