import { Controller } from "@hotwired/stimulus";

// Fills a hidden field with the browser's time zone, e.g. "America/Chicago".
export default class extends Controller<HTMLInputElement> {
  override connect(): void {
    this.element.value = new Intl.DateTimeFormat().resolvedOptions().timeZone;
  }
}
