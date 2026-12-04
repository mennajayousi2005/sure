# The current Zakat year split into twelve lunar months, for the timeline on
# the Zakat page. Each month is marked by whether net wealth was at or above
# nisab on its last day (or today, for the month in progress).
#
# The year shown is the one that ended on the anniversary when Zakat is due,
# and the one running towards the next anniversary otherwise. With no hawl
# started there is nothing to draw.
class Zakat::HawlTimeline
  SEGMENTS = 12

  Segment = Data.define(:starts_on, :ends_on, :state)

  def initialize(calculator)
    @calculator = calculator
  end

  def present?
    window.present?
  end

  def starts_on = window&.first
  def ends_on = window&.last

  def segments
    @segments ||= present? ? build_segments : []
  end

  # How far through the year today falls, as a percentage, while the year is
  # still running. Nil once the year has ended.
  def today_percent
    return unless present? && as_of < ends_on

    ((as_of - starts_on).to_f / (ends_on - starts_on) * 100).clamp(0, 100).round(1)
  end

  def months_met
    segments.count { |segment| segment.state == :met }
  end

  def months_elapsed
    segments.count { |segment| segment.state != :upcoming }
  end

  private
    attr_reader :calculator

    def as_of = calculator.as_of
    def result = calculator.result

    def window
      return @window if defined?(@window)

      hawl = result.hawl
      days = result.rate.hawl_days
      finish = if result.status == :due then result.due_on
      else hawl&.next_due_on || hawl&.completes_on
      end
      @window = finish && [ finish - days, finish ]
    end

    def build_segments
      length = (ends_on - starts_on).to_f / SEGMENTS
      (0...SEGMENTS).map do |n|
        seg_start = starts_on + (n * length).round
        seg_end = n == SEGMENTS - 1 ? ends_on : starts_on + ((n + 1) * length).round - 1
        Segment.new(starts_on: seg_start, ends_on: seg_end, state: state_for(seg_start, seg_end))
      end
    end

    def state_for(seg_start, seg_end)
      return :upcoming if seg_start > as_of

      snapshot = Zakat::Calculator.new(user: calculator.user, as_of: [ seg_end, as_of ].min, with_hawl: false).result
      nisab = snapshot.nisab&.amount
      return :unknown if nisab.nil?

      snapshot.net_wealth >= nisab ? :met : :below
    end
end
