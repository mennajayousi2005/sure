import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="confirm-dialog"
// See javascript/controllers/application.js for how this is wired up
export default class extends Controller {
  static targets = ["title", "subtitle", "confirmButton"];

  handleConfirm(rawData, sourceElement) {
    const data = this.#normalizeRawData(rawData);

    this.#prepareDialog(data);
    this.#matchDirection(sourceElement);

    this.element.returnValue = "";
    this.element.showModal();

    return new Promise((resolve) => {
      this.element.addEventListener(
        "close",
        () => {
          const isConfirmed = this.element.returnValue === "confirm";
          resolve(isConfirmed);
        },
        { once: true },
      );
    });
  }

  #prepareDialog(data) {
    const variant = data.variant || "primary";

    this.confirmButtonTargets.forEach((button) => {
      if (button.dataset.variant === variant) {
        button.removeAttribute("hidden");
      } else {
        button.setAttribute("hidden", true);
      }

      button.textContent = data.confirmText || "Confirm";
    });

    this.titleTarget.textContent = data.title || "Are you sure?";
    // Text, never HTML: bodies interpolate record names (merchants, accounts,
    // brokerages, tickers) that come from bank feeds, providers and other
    // family members, however the caller built the confirmation.
    this.subtitleTarget.textContent =
      data.body || "This action cannot be undone.";
  }

  // The dialog sits at the document root, outside any page that reads right
  // to left (such as the Arabic Zakat pages), so it takes the direction and
  // language of the element that asked for confirmation.
  #matchDirection(sourceElement) {
    const scope = sourceElement?.closest?.("[dir]");

    for (const attribute of ["dir", "lang"]) {
      const value = scope?.getAttribute(attribute);
      if (value) {
        this.element.setAttribute(attribute, value);
      } else {
        this.element.removeAttribute(attribute);
      }
    }
  }

  // If data is a string, it's the title.  Otherwise, return the parsed object.
  #normalizeRawData(rawData) {
    try {
      const parsed = JSON.parse(rawData);

      if (typeof parsed === "boolean") {
        return { title: "Are you sure?" };
      }

      return parsed;
    } catch (e) {
      return { title: rawData };
    }
  }
}
