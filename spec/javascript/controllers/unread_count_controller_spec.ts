import {bootStimulus} from "support/stimulus";
import UnreadCountController from "controllers/unread_count_controller";
import {ensure} from "helpers/ensure";

function storyItem(read: boolean): string {
  const target = "data-unread-count-target='story'";
  if (read) {
    return `<li class='story story--read' ${target}></li>`;
  }

  return `<li class='story' ${target}></li>`;
}

async function setupController(stories: boolean[]): Promise<void> {
  // Static test fixture — safe to use innerHTML
  document.body.innerHTML = [
    "<div id='stories'",
    "     data-controller='unread-count'",
    "     data-action='story:read-changed->unread-count#update'",
    "     data-unread-count-title-value='Stringer'>",
    "  <ul id='story-list'>",
    ...stories.map(storyItem),
    "  </ul>",
    "</div>",
  ].join("\n");

  await bootStimulus("unread-count", UnreadCountController);
}

function storyList(): HTMLElement {
  return ensure(document.querySelector<HTMLElement>("#story-list"));
}

async function targetsObserved(): Promise<void> {
  await new Promise((resolve) => { setTimeout(resolve, 0); });
}

function markRead(story: Element): void {
  story.classList.add("story--read");
  story.dispatchEvent(new CustomEvent("story:read-changed", {bubbles: true}));
}

describe("unread-count", () => {
  it("shows the unread count in the title on connect", async () => {
    await setupController([false, false, true]);

    expect(document.title).toBe("(2) Stringer");
  });

  it("shows the plain title when all stories are read", async () => {
    await setupController([true, true]);

    expect(document.title).toBe("Stringer");
  });

  it("clears the count when a story announces read-changed", async () => {
    await setupController([false, true]);

    markRead(ensure(storyList().querySelector(".story:not(.story--read)")));

    expect(document.title).toBe("Stringer");
  });

  it("counts stories added after connect", async () => {
    await setupController([]);
    expect(document.title).toBe("Stringer");

    storyList().insertAdjacentHTML("beforeend", storyItem(false));
    await targetsObserved();

    expect(document.title).toBe("(1) Stringer");
  });
});
