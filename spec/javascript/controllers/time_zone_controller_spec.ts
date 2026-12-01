import { bootStimulus } from "support/stimulus";
import TimeZoneController from "controllers/time_zone_controller";

function buildField(): HTMLInputElement {
  const field = document.createElement("input");
  field.type = "hidden";
  field.value = "UTC";
  field.dataset.controller = "time-zone";
  document.body.replaceChildren(field);

  return field;
}

describe("connect", () => {
  it("fills the field with the browser's time zone", async () => {
    vi.spyOn(Intl.DateTimeFormat.prototype, "resolvedOptions")
      .mockReturnValue({
        calendar: "gregory",
        locale: "en-US",
        numberingSystem: "latn",
        timeZone: "America/New_York",
      });
    const field = buildField();

    await bootStimulus("time-zone", TimeZoneController);

    expect(field.value).toBe("America/New_York");
  });
});
