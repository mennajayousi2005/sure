import { Controller } from "@hotwired/stimulus";

// Shows the Hijri (Umm al-Qura) date next to a Gregorian date, using the
// browser's built-in calendar support. Ruby has no Hijri calendar, so this is
// done for display only; the Zakat calculation itself counts days.
//
//   <span data-controller="hijri-date" data-hijri-date-date-value="2026-11-12"></span>
export default class extends Controller {
  static values = { date: String };

  connect() {
    if (!this.dateValue) return;

    try {
      const [year, month, day] = this.dateValue.split("-").map(Number);
      const date = new Date(Date.UTC(year, month - 1, day, 12));
      const formatted = new Intl.DateTimeFormat(
        `${this.element.closest("[lang]")?.lang || "en"}-u-ca-islamic-umalqura`,
        { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" },
      ).format(date);
      this.element.textContent = ` (${formatted})`;
    } catch {
      this.element.textContent = "";
    }
  }
}
